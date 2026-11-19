import type { ExtensionAPI, ExtensionCommandContext } from "@earendil-works/pi-coding-agent";
import { fail, run } from "../lib/run-command.ts";
import { openWindow, requireTmux, waitUntilUp } from "./captain.ts";
import { type Agent, describeActivity, list, writeMember } from "./registry.ts";
import { type Crew, CUSTOM_TYPE, joined } from "./state.ts";

const waitingFirst = (a: Agent, b: Agent) =>
	Number(b.live?.activity === "waiting") - Number(a.live?.activity === "waiting");

export async function refreshWidget(crew: Crew): Promise<void> {
	const ctx = crew.ctx;
	if (!ctx?.hasUI || !crew.repo || crew.role !== "captain") return;
	const agents = (await list(crew.repo).catch(() => [])).sort(waitingFirst);
	if (agents.length === 0) return ctx.ui.setWidget(CUSTOM_TYPE, undefined);
	const theme = ctx.ui.theme;
	ctx.ui.setWidget(
		CUSTOM_TYPE,
		agents.map((a) => {
			const color = !a.live ? "dim" : a.live.activity === "waiting" ? "warning" : "muted";
			return `${theme.fg("accent", a.name)} ${theme.fg(color, describeActivity(a))}`;
		}),
	);
}

async function pick(ctx: ExtensionCommandContext, agents: Agent[], title: string): Promise<Agent | undefined> {
	if (agents.length === 0) return undefined;
	const labels = agents.map((a) => `${a.name}: ${describeActivity(a)}`);
	const choice = await ctx.ui.select(title, labels);
	return choice === undefined ? undefined : agents[labels.indexOf(choice)];
}

async function focus(crew: Crew, ctx: ExtensionCommandContext, name: string) {
	const agents = (await list(joined(crew).repo)).filter((a) => a.live).sort(waitingFirst);
	const agent = name ? agents.find((a) => a.name === name) : await pick(ctx, agents, "Switch to subagent");
	if (!agent) return ctx.ui.notify(name ? `No running subagent "${name}".` : "No running subagents.", "info");
	const target = agent.tmuxWindowId ?? `=${agent.name}`;
	const result = await run("tmux", ["select-window", "-t", target], { cwd: ctx.cwd });
	if (result.code !== 0) fail("tmux select-window", result);
}

async function attach(crew: Crew, ctx: ExtensionCommandContext, name: string) {
	requireTmux();
	const { id } = joined(crew);
	const stopped = (await list(joined(crew).repo)).filter((a) => !a.live);
	const agent = name ? stopped.find((a) => a.name === name) : await pick(ctx, stopped, "Reopen subagent");
	if (!agent) return ctx.ui.notify(name ? `No stopped subagent "${name}".` : "No stopped subagents.", "info");
	const tmuxWindowId = await openWindow(agent, id, ["--session", agent.sessionFile ?? agent.sessionId], ctx.cwd);
	const { live: _, ...member } = agent;
	await writeMember({ ...member, tmuxWindowId });
	await waitUntilUp(agent.id);
	ctx.ui.notify(`Reopened "${agent.name}" in tmux window "${agent.name}".`, "info");
	await refreshWidget(crew);
}

export default function (pi: ExtensionAPI, crew: Crew) {
	if (crew.role !== "captain") return;
	pi.registerCommand("crew", {
		description: "Switch to a subagent's tmux window: /crew [name]; reopen a stopped one: /crew attach [name]",
		getArgumentCompletions: (prefix) =>
			"attach".startsWith(prefix) ? [{ value: "attach", label: "attach" }] : null,
		handler: async (args, ctx) => {
			const [first = "", second = ""] = args.trim().split(/\s+/);
			try {
				if (first === "attach") await attach(crew, ctx, second);
				else await focus(crew, ctx, first);
			} catch (error) {
				ctx.ui.notify((error as Error).message, "error");
			}
		},
	});
}
