import { readdir, readFile, rm, rmdir } from "node:fs/promises";
import { dirname, join } from "node:path";
import { StringEnum } from "@earendil-works/pi-ai";
import { type ExtensionAPI, getAgentDir } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import { jjOutput, jjWithLog } from "../lib/jj/run.ts";
import { addWorkspace, forgetWorkspace, refreshWorkspace } from "../lib/jj/workspace.ts";
import { fail, run } from "../lib/run-command.ts";
import { READ_ONLY, text } from "../lib/tool-result.ts";
import { removeNotes } from "./notes.ts";
import { agentId, checkSocketPath } from "./paths.ts";
import {
	type Agent,
	describeActivity,
	find,
	list,
	readMember,
	readStatus,
	removeMember,
	writeMember,
} from "./registry.ts";
import { isRunning, send } from "./socket.ts";
import { CAPTAIN, type Crew, requireJoined } from "./state.ts";

const START_TIMEOUT_MS = 30_000;
const STOP_TIMEOUT_MS = 15_000;

async function pollUntil(check: () => Promise<boolean>, timeoutMs: number, signal?: AbortSignal): Promise<boolean> {
	const deadline = Date.now() + timeoutMs;
	while (Date.now() < deadline && !signal?.aborted) {
		if (await check()) return true;
		await new Promise((r) => setTimeout(r, 500));
	}
	return false;
}

export function requireTmux(): void {
	if (!process.env.TMUX) throw new Error("Crew subagents run in tmux windows; start this pi inside tmux.");
}

// Window names can repeat across repositories; ids cannot.
export async function openWindow(agent: Agent, captainId: string, piArgs: string[], cwd: string): Promise<string> {
	const result = await run(
		"tmux",
		[
			"new-window",
			"-d",
			"-P",
			"-F",
			"#{window_id}",
			"-n",
			agent.name,
			"-c",
			agent.workspace,
			"-e",
			`PI_CREW_ID=${agent.id}`,
			"-e",
			`PI_CREW_NAME=${agent.name}`,
			"-e",
			`PI_CREW_CAPTAIN_ID=${captainId}`,
			...(agent.readOnly ? ["-e", "PI_CREW_READ_ONLY=1"] : []),
			"pi",
			...piArgs,
		],
		{ cwd },
	);
	if (result.code !== 0) fail("tmux new-window", result);
	return result.stdout.trim();
}

export async function waitUntilRunning(id: string, signal?: AbortSignal): Promise<void> {
	if (!(await pollUntil(() => isRunning(id), START_TIMEOUT_MS, signal))) {
		throw new Error(`"${id}" did not start within ${START_TIMEOUT_MS / 1000} s; check its tmux window.`);
	}
}

interface SessionEntry {
	type: string;
	message?: {
		role: string;
		content: string | Array<{ type: string; text?: string; name?: string; arguments?: unknown }>;
		toolName?: string;
		customType?: string;
	};
}

function clip(value: string, max = 400): string {
	const flat = value.replace(/\s+/g, " ").trim();
	return flat.length > max ? `${flat.slice(0, max)}…` : flat;
}

function formatSessionEntry({ message }: SessionEntry): string | undefined {
	if (!message || message.role === "system") return undefined;
	const blocks = typeof message.content === "string" ? [{ type: "text", text: message.content }] : message.content;
	const parts = blocks.map((b) => {
		if (b.type === "text" && b.text) return clip(b.text);
		if (b.type === "toolCall") return `→ ${b.name} ${clip(JSON.stringify(b.arguments ?? {}), 200)}`;
		return undefined;
	});
	const body = parts.filter(Boolean).join("\n");
	if (!body) return undefined;
	const who = message.role === "toolResult" ? `${message.role} (${message.toolName})` : message.role;
	return `[${who}] ${message.role === "toolResult" ? clip(body, 200) : body}`;
}

async function transcriptTail(sessionFile: string, count: number): Promise<string> {
	const lines = (await readFile(sessionFile, "utf8")).split("\n").filter(Boolean);
	const entries = lines
		.map((l) => {
			try {
				return JSON.parse(l) as SessionEntry;
			} catch {
				return undefined;
			}
		})
		.filter((e): e is SessionEntry => e?.type === "message");
	return entries
		.map(formatSessionEntry)
		.filter((e): e is string => e !== undefined)
		.slice(-count)
		.join("\n\n");
}

// A subagent's own work: what it added on top of what `@` already has, never immutable history.
function workOf(name: string): string {
	return `mutable() & (::${name}@ ~ ::@)`;
}

async function diffStat(agent: Agent, cwd: string): Promise<string> {
	return jjOutput(["diff", "--stat", "-r", workOf(agent.name)], cwd).catch(() => "?");
}

// Pi's default session directory for `workspace`.
function sessionDir(workspace: string): string {
	return join(getAgentDir(), "sessions", `--${workspace.slice(1).replace(/[/\\:]/g, "-")}--`);
}

// Only the subagent's own sessions: the user may have started others in its workspace.
async function removeSessions(agent: Agent): Promise<void> {
	const dir = sessionDir(agent.workspace);
	const own = (await readdir(dir).catch(() => [])).filter((f) => f.endsWith(`_${agent.sessionId}.jsonl`));
	const files = [...own.map((f) => join(dir, f)), ...(agent.sessionFile ? [agent.sessionFile] : [])];
	await Promise.all(files.map((f) => rm(f, { force: true })));
	const dirs = new Set([dir, ...files.map((f) => dirname(f))]);
	await Promise.all([...dirs].map((d) => rmdir(d).catch(() => undefined)));
}

// Undoes a spawn that failed before the subagent came up, so the name can be reused.
async function rollBack(agent: Agent, cwd: string): Promise<void> {
	const window = agent.tmuxWindowId;
	const steps = [
		async () => window && (await run("tmux", ["kill-window", "-t", window], { cwd })),
		() => forgetWorkspace(cwd, cwd, agent.name, true),
		() => removeSessions(agent),
		() => removeMember(agent.id),
	];
	for (const step of steps) await step().catch(() => undefined);
}

export default function (pi: ExtensionAPI, crew: Crew, promptGuidelines: string[]) {
	pi.registerTool({
		name: "crew_spawn",
		label: "Crew spawn",
		description:
			"Start a subagent: a new pi in its own jj workspace (`../<repo>.workspaces/<name>`) and tmux window, working on `task`. The user can talk to it directly in that window.",
		promptGuidelines,
		parameters: Type.Object({
			name: Type.String({ description: "Subagent and workspace name, e.g. the issue ID" }),
			task: Type.String({
				description: "Self-contained brief: goal, relevant files, constraints and how to tell it is done",
			}),
			revision: Type.Optional(Type.String({ description: "Base of its workspace (default: trunk())" })),
			fork: Type.Optional(Type.Boolean({ description: "Start from a copy of this conversation" })),
			readOnly: Type.Optional(Type.Boolean({ description: "Allow only read-only tools, e.g. for reviews" })),
		}),
		async execute(_id, p, signal, _u, ctx) {
			requireTmux();
			const { id: captainId, repo } = requireJoined(crew);
			if (p.name === CAPTAIN) throw new Error(`"${CAPTAIN}" is reserved.`);
			const id = agentId(repo, p.name);
			checkSocketPath(id);
			if (await readMember(id)) {
				throw new Error(`Subagent "${p.name}" already exists; use \`/crew reopen\` or \`crew_stop\`.`);
			}
			const sessionFile = ctx.sessionManager.getSessionFile();
			if (p.fork && !sessionFile) throw new Error("This session is not saved to a file, so it cannot be forked.");

			const { path } = await addWorkspace(ctx.cwd, p.name, p.revision, signal);
			const agent: Agent = {
				id,
				name: p.name,
				repo,
				workspace: path,
				sessionId: `crew-${p.name}-${Date.now().toString(36)}`,
				captainId,
				createdAt: new Date().toISOString(),
				readOnly: p.readOnly,
			};
			const fork = p.fork && sessionFile ? ["--fork", sessionFile] : [];
			const args = ["--session-id", agent.sessionId, "-n", p.name, ...fork];
			try {
				await writeMember(agent);
				agent.tmuxWindowId = await openWindow(agent, captainId, args, ctx.cwd);
				await writeMember(agent);
				await waitUntilRunning(id, signal);
				// Over the socket rather than argv, which other users can read.
				await send(id, { type: "message", from: CAPTAIN, text: p.task });
			} catch (error) {
				await rollBack(agent, ctx.cwd);
				throw new Error(`${(error as Error).message}\nRemoved the half-started subagent "${p.name}".`);
			}
			return text(`Subagent "${p.name}" is running in tmux window "${p.name}", workspace ${path}.`);
		},
	});

	pi.registerTool({
		name: "crew_list",
		label: "Crew list",
		description: "List this repository's subagents with what each is doing and its changes.",
		promptGuidelines,
		annotations: READ_ONLY,
		parameters: Type.Object({}),
		async execute(_id, _p, _signal, _u, ctx) {
			const agents = await list(requireJoined(crew).repo);
			if (agents.length === 0) return text("No subagents.");
			const blocks = await Promise.all(
				agents.map(async (a) => {
					const prompt = a.status?.prompt ? `\n    last prompt: ${clip(a.status.prompt, 120)}` : "";
					const diff = (await diffStat(a, ctx.cwd)) || "no changes";
					return `${a.name}: ${describeActivity(a)}${prompt}\n    ${a.workspace}\n${diff.replace(/^/gm, "    ")}`;
				}),
			);
			return text(blocks.join("\n\n"));
		},
	});

	pi.registerTool({
		name: "crew_status",
		label: "Crew status",
		description: "Show a subagent's status and the last turns of its conversation.",
		promptGuidelines,
		annotations: READ_ONLY,
		parameters: Type.Object({
			name: Type.String(),
			turns: Type.Optional(Type.Integer({ minimum: 1, description: "Messages to show (default 10)" })),
		}),
		async execute(_id, p) {
			const agent = await find(requireJoined(crew).repo, p.name);
			const head = `${agent.name}: ${describeActivity(agent)}`;
			if (!agent.sessionFile) return text(`${head}\n\nNo conversation yet.`);
			return text(`${head}\n\n${await transcriptTail(agent.sessionFile, p.turns ?? 10)}`);
		},
	});

	pi.registerTool({
		name: "crew_land",
		label: "Crew land",
		description:
			"Bring an idle subagent's work into this workspace: `squash` moves its changes into `@`, `rebase` puts its commits on top of `@`. Conflicts are recorded in the commits: check the returned log.",
		promptGuidelines,
		parameters: Type.Object({
			name: Type.String(),
			mode: StringEnum(["squash", "rebase"] as const),
		}),
		async execute(_id, p, signal, _u, ctx) {
			const agent = await find(requireJoined(crew).repo, p.name);
			if (agent.status && agent.status.activity !== "idle") {
				throw new Error(`"${p.name}" is ${describeActivity(agent)}; wait until it is idle.`);
			}
			await refreshWorkspace(agent.workspace, signal);
			const work = workOf(p.name);
			const args =
				p.mode === "squash"
					? ["squash", "--from", work, "--into", "@", "--use-destination-message"]
					: ["rebase", "-s", `roots(${work})`, "-o", "@"];
			return jjWithLog(args, ctx.cwd, signal);
		},
	});

	pi.registerTool({
		name: "crew_stop",
		label: "Crew stop",
		description:
			"Stop a subagent. With `forget`, also forget its workspace and delete its directory, sessions and notes; that refuses changes no bookmark or other workspace points to unless `force`.",
		promptGuidelines,
		parameters: Type.Object({
			name: Type.String(),
			forget: Type.Optional(Type.Boolean()),
			force: Type.Optional(
				Type.Boolean({ description: "With `forget`, drop changes no bookmark or other workspace points to" }),
			),
		}),
		async execute(_id, p, signal, _u, ctx) {
			const agent = await find(requireJoined(crew).repo, p.name);
			if (agent.status) {
				// The agent may exit before its reply arrives; the poll below decides.
				await send(agent.id, { type: "stop", from: CAPTAIN }).catch(() => undefined);
				const stopped = await pollUntil(async () => !(await readStatus(agent.id)), STOP_TIMEOUT_MS, signal);
				if (!stopped) {
					throw new Error(`"${p.name}" did not stop; it may be busy or waiting for you in its window.`);
				}
			}
			if (!p.forget) return text(`Stopped "${p.name}". Reopen it with \`/crew reopen\`.`);
			const { path, deleted } = await forgetWorkspace(ctx.cwd, ctx.cwd, p.name, p.force, signal);
			await removeSessions(agent);
			const notes = await removeNotes(agent.repo, agent.name);
			await removeMember(agent.id);
			return text(
				`Stopped "${p.name}" and forgot its workspace${deleted ? `, deleting ${path}` : ""}, its sessions and ${notes} note(s).`,
			);
		},
	});
}
