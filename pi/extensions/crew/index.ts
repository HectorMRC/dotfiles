import type { Server } from "node:net";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { Box, Text } from "@earendil-works/pi-tui";
import { mainRoot, workspaceRoot } from "../lib/jj/paths.ts";
import registerCommands, { refreshWidget } from "./commands.ts";
import registerCaptainTools from "./captain.ts";
import { noteIndex, registerNoteTools } from "./notes.ts";
import registerReadOnly from "./read-only.ts";
import { agentId } from "./paths.ts";
import { type Activity, type Live, readMember, removeLive, writeLive, writeMember } from "./registry.ts";
import { close, listen, type Message, send } from "./socket.ts";
import { CAPTAIN, CUSTOM_TYPE, fromEnv } from "./state.ts";
import registerSubagentTools, { registerSend } from "./subagent.ts";

interface CrewDetails {
	from: string;
	kind: Message["type"];
}

const HAND_OFF =
	"Before changing files for a task with several steps, ask the user whether to hand it to a subagent with `crew_spawn` instead of working here. Ask once per task; if they decline, continue here. Skip this for questions and small fixes, and when the user already chose where to do the work, such as by executing a plan. For reviews of a branch, PR or larger work, offer a read-only review subagent as the `code-review` skill describes.";

export default function (pi: ExtensionAPI) {
	const crew = fromEnv();
	let server: Server | undefined;
	let timer: NodeJS.Timeout | undefined;
	let live: Live | undefined;
	let beforePrompt: Pick<Live, "activity" | "tool"> | undefined;
	let inDefaultWorkspace = false;

	const promptGuidelines =
		crew.role === "captain"
			? [
					"Use `crew_spawn` to hand a task to a subagent working in parallel in its own jj workspace; give it a self-contained brief: goal, relevant files, constraints and how to tell it is done.",
					"Use `crew_list` and `crew_status` to see what subagents are doing, and `crew_land` to bring their finished work into this workspace.",
				]
			: [
					"You are a crew subagent: stay inside your own workspace, use `crew_send` to ask the captain (`captain`) when blocked, and `crew_report` once the task is done.",
				];

	registerSend(pi, crew, promptGuidelines);
	if (crew.role === "captain") registerCaptainTools(pi, crew, promptGuidelines);
	else registerSubagentTools(pi, crew, promptGuidelines);
	registerNoteTools(pi, crew, promptGuidelines);
	registerCommands(pi, crew);
	registerReadOnly(pi, crew);

	pi.registerMessageRenderer<CrewDetails>(CUSTOM_TYPE, (message, { outputPad }, theme) => {
		const from = message.details?.from ?? "crew";
		const label = theme.fg("customMessageLabel", theme.bold(`[crew] ${from}`));
		const box = new Box(outputPad, 1, (t) => theme.bg("customMessageBg", t));
		box.addChild(new Text(`${label}\n${message.content}`, 0, 0));
		return box;
	});

	const deliver = (message: Message, ctx: ExtensionContext) => {
		switch (message.type) {
			case "ping":
				return;
			case "message":
			case "report":
				pi.sendMessage(
					{
						customType: CUSTOM_TYPE,
						content: message.type === "report" ? `Report: ${message.text}` : message.text,
						display: true,
						details: { from: message.from, kind: message.type },
					},
					{
						deliverAs: message.type === "message" && message.urgent ? "steer" : "followUp",
						triggerTurn: true,
					},
				);
				break;
			case "settled":
				pi.sendMessage(
					{
						customType: CUSTOM_TYPE,
						content: `${message.from} is idle.`,
						display: false,
						details: { from: message.from, kind: message.type },
					},
					{ deliverAs: "nextTurn" },
				);
				ctx.ui.notify(`crew: ${message.from} is idle`, "info");
				break;
			case "waiting":
				ctx.ui.notify(
					`crew: ${message.from} is waiting for you${message.title ? `: ${message.title}` : ""}`,
					"warning",
				);
				break;
			case "resumed":
				break;
			case "stop":
				ctx.shutdown();
				return;
		}
		if (crew.role === "captain") void refreshWidget(crew);
	};

	// Best effort: a missing captain or registry must never break the session.
	const quietly = (promise: Promise<unknown>) => void promise.catch(() => undefined);

	const update = (activity: Activity, patch: Partial<Live> = {}) => {
		if (!live) return;
		const updated = new Date().toISOString();
		live = { ...live, activity, tool: undefined, waitingFor: undefined, ...patch, updated };
		quietly(writeLive(live));
	};

	const tellCaptain = (message: Message) => {
		if (crew.role === "subagent" && crew.captain) quietly(send(crew.captain, message));
	};

	pi.on("session_start", async (_event, ctx) => {
		crew.ctx = ctx;
		try {
			crew.repo = await mainRoot(ctx.cwd);
			inDefaultWorkspace = (await workspaceRoot(ctx.cwd)) === crew.repo;
		} catch {
			return;
		}
		if (crew.role === "captain") crew.id = agentId(crew.repo);
		const id = crew.id as string;
		try {
			server = await listen(id, (message) => deliver(message, crew.ctx ?? ctx));
		} catch (error) {
			if (crew.role === "captain") crew.id = undefined;
			ctx.ui.notify(`crew: ${(error as Error).message} Crew tools are disabled here.`, "warning");
			return;
		}

		if (crew.role === "subagent") {
			live = { id, pid: process.pid, activity: "idle", updated: new Date().toISOString() };
			await writeLive(live);
			const member = await readMember(id);
			const sessionFile = ctx.sessionManager.getSessionFile();
			if (member && sessionFile && member.sessionFile !== sessionFile) {
				await writeMember({ ...member, sessionFile });
			}
		} else {
			await refreshWidget(crew);
			timer = setInterval(() => void refreshWidget(crew), 5000);
		}
	});

	pi.on("session_shutdown", async () => {
		if (timer) clearInterval(timer);
		timer = undefined;
		if (server && crew.id) await close(server, crew.id).catch(() => undefined);
		server = undefined;
		if (live) await removeLive(live.id);
		live = undefined;
		crew.ctx?.ui.setWidget(CUSTOM_TYPE, undefined);
		crew.ctx = undefined;
	});

	pi.on("before_agent_start", async (event) => {
		if (event.messageType === "user") update("working", { prompt: event.prompt.slice(0, 200) });
		if (!crew.repo || !crew.id) return;
		const role =
			crew.role === "captain"
				? `You are the captain of this repository's crew. Subagents are addressed by name.${inDefaultWorkspace ? `\n\n${HAND_OFF}` : ""}`
				: `You are crew subagent "${crew.name}", working in your own jj workspace. The captain is addressed as "${CAPTAIN}".${crew.readOnly ? " You are read-only: never change files." : ""}`;
		const index = await noteIndex(crew.repo);
		event.systemPromptOptions.sections.crew = `${role}\n\nShared notes (read with \`crew_note_read\`):\n${index || "(none yet)"}`;
	});

	pi.on("agent_start", () => update("working", { prompt: live?.prompt }));
	pi.on("tool_execution_start", (event) => update("working", { prompt: live?.prompt, tool: event.toolName }));
	pi.on("tool_execution_end", () => update("working", { prompt: live?.prompt }));

	pi.on("ui_prompt_start", (event) => {
		// Titles may carry theme colours.
		const title = event.title?.replace(/\x1b\[[0-9;]*m/g, "");
		if (live && live.activity !== "waiting") beforePrompt = { activity: live.activity, tool: live.tool };
		update("waiting", { prompt: live?.prompt, waitingFor: title });
		if (crew.role !== "subagent") return;
		tellCaptain({ type: "waiting", from: crew.name, title });
		// tmux flags the window in its status bar.
		process.stdout.write("\x07");
	});
	// Prompts also open while idle, e.g. plan mode's picker after a run settles.
	pi.on("ui_prompt_end", () => {
		update(beforePrompt?.activity ?? "working", { prompt: live?.prompt, tool: beforePrompt?.tool });
		beforePrompt = undefined;
		tellCaptain({ type: "resumed", from: crew.name });
	});

	pi.on("agent_settled", () => {
		update("idle", { prompt: live?.prompt });
		tellCaptain({ type: "settled", from: crew.name });
	});
}
