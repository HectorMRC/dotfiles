import type { AgentMessage } from "@earendil-works/pi-agent-core";
import type { AssistantMessage, TextContent } from "@earendil-works/pi-ai";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { Key, truncateToWidth } from "@earendil-works/pi-tui";
import { type PlanEditorMode, PlanModeEditor } from "./editor.ts";
import { extractTodoItems, markCompletedSteps, type TodoItem } from "./todo-items.ts";

const PLAN_MODE_TOOLS = ["read", "rg", "fd", "ls"];
const NORMAL_MODE_TOOLS = ["read", "edit", "write", "rg", "fd", "ls"];
const PLAN_MANAGED_TOOLS = new Set<string>([...PLAN_MODE_TOOLS, ...NORMAL_MODE_TOOLS]);
// Loads deferred tools, such as MCP ones. Plan mode keeps only the read-only matches.
const TOOL_SEARCH = "tool_search";
// From the crew extension.
const CREW_SPAWN = "crew_spawn";
const HAND_OFF_CHOICE = "Hand off to a subagent";

const DONE_TAG_INSTRUCTIONS = `Mark each step as soon as it is finished: write [DONE:n] (n = step number) in your
visible response text, never only in reasoning, right after completing step n, before starting the next step.
This includes steps you find already done: verify them, then tag them.
Never end a turn with a finished step untagged.
Do not save the tags up for a final summary: progress is tracked live from them.`;

interface PlanModeState {
	enabled: boolean;
	todos?: TodoItem[];
	executing?: boolean;
	toolsBeforePlanMode?: string[];
}

function isAssistantMessage(m: AgentMessage): m is AssistantMessage {
	return m.role === "assistant" && Array.isArray(m.content);
}

function getTextContent(message: AssistantMessage): string {
	return message.content
		.filter((block): block is TextContent => block.type === "text")
		.map((block) => block.text)
		.join("\n");
}

export default function planModeExtension(pi: ExtensionAPI): void {
	let planModeEnabled = false;
	let executionMode = false;
	let todoItems: TodoItem[] = [];
	let toolsBeforePlanMode: string[] | undefined;
	let editor: PlanModeEditor | undefined;

	function editorMode(): PlanEditorMode {
		if (planModeEnabled) return "plan";
		if (executionMode && todoItems.length > 0) return "executing";
		return "normal";
	}

	function installEditor(ctx: ExtensionContext): void {
		if (!ctx.hasUI) return;
		ctx.ui.setStatus("plan-mode", undefined);
		ctx.ui.setEditorComponent((tui, theme, keybindings) => {
			editor = new PlanModeEditor(tui, theme, keybindings, {
				mode: editorMode,
				progress: () => {
					const current = todoItems.findIndex((t) => !t.completed);
					return { current: current === -1 ? todoItems.length : current + 1, total: todoItems.length };
				},
				theme: () => ctx.ui.theme,
				ctx: () => ctx,
			});
			return editor;
		});
	}

	pi.registerFlag("plan", {
		description: "Start in plan mode (read-only exploration)",
		type: "boolean",
		default: false,
	});

	function updateStatus(ctx: ExtensionContext): void {
		editor?.refresh();

		const current = todoItems.findIndex((t) => !t.completed);
		if (executionMode && current !== -1) {
			const theme = ctx.ui.theme;
			const lines: string[] = [];
			const previous = todoItems.slice(0, current).findLast((t) => t.completed);
			if (previous) lines.push(theme.fg("dim", `☑ ${theme.strikethrough(previous.title)}`));
			const currentItem = todoItems[current];
			if (currentItem) {
				lines.push(theme.bold(`☐ ${currentItem.title}`));
				if (currentItem.description) lines.push(`  ${currentItem.description}`);
			}
			const next = todoItems.slice(current + 1).find((t) => !t.completed);
			if (next) {
				lines.push(theme.fg("muted", `☐ ${next.title}`));
				if (next.description) lines.push(theme.fg("muted", `  ${next.description}`));
			}
			ctx.ui.setWidget("plan-todos", () => ({
				render: (width: number) => lines.map((line) => truncateToWidth(line, width, "…")),
				invalidate: () => {},
			}));
		} else {
			ctx.ui.setWidget("plan-todos", undefined);
		}
	}

	function uniqueToolNames(toolNames: string[]): string[] {
		return [...new Set(toolNames)];
	}

	function isPlanModeTool(name: string): boolean {
		if (name === TOOL_SEARCH || PLAN_MODE_TOOLS.includes(name)) return true;
		return pi.getAllTools().find((t) => t.name === name)?.annotations?.readOnlyHint === true;
	}

	function getPlanModeTools(activeToolNames: string[]): string[] {
		return uniqueToolNames([...activeToolNames.filter(isPlanModeTool), ...PLAN_MODE_TOOLS]);
	}

	function getNormalModeTools(activeToolNames: string[]): string[] {
		return uniqueToolNames([
			...NORMAL_MODE_TOOLS,
			...activeToolNames.filter((name) => !PLAN_MANAGED_TOOLS.has(name)),
		]);
	}

	function enablePlanModeTools(): void {
		if (toolsBeforePlanMode === undefined) {
			toolsBeforePlanMode = pi.getActiveTools();
		}
		pi.setActiveTools(getPlanModeTools(toolsBeforePlanMode));
	}

	function restoreNormalModeTools(): void {
		const active = pi.getActiveTools();
		// Keeps the tools loaded with tool_search during plan mode.
		pi.setActiveTools(
			toolsBeforePlanMode ? uniqueToolNames([...toolsBeforePlanMode, ...active]) : getNormalModeTools(active),
		);
		toolsBeforePlanMode = undefined;
	}

	function persistState(): void {
		pi.appendEntry("plan-mode", {
			enabled: planModeEnabled,
			todos: todoItems,
			executing: executionMode,
			toolsBeforePlanMode,
		});
	}

	function completePlan(ctx: ExtensionContext): void {
		const completedList = todoItems.map((t) => `~~${t.text}~~`).join("\n");
		pi.sendMessage(
			{ customType: "plan-complete", content: `**Plan Complete!** ✓\n\n${completedList}`, display: true },
			{ triggerTurn: false },
		);
		executionMode = false;
		todoItems = [];
		updateStatus(ctx);
		persistState();
	}

	function togglePlanMode(ctx: ExtensionContext): void {
		planModeEnabled = !planModeEnabled;
		executionMode = false;
		todoItems = [];

		if (planModeEnabled) {
			enablePlanModeTools();
			ctx.ui.notify("Plan mode enabled. Only read-only tools are available.");
		} else {
			restoreNormalModeTools();
			ctx.ui.notify("Plan mode disabled. Full access restored.");
		}
		updateStatus(ctx);
		persistState();
	}

	pi.registerCommand("plan", {
		description: "Toggle plan mode (read-only exploration)",
		handler: async (_args, ctx) => togglePlanMode(ctx),
	});

	pi.registerCommand("todos", {
		description: "Show current plan todo list",
		handler: async (_args, ctx) => {
			if (todoItems.length === 0) {
				ctx.ui.notify("No todos. Create a plan first with /plan", "info");
				return;
			}
			const list = todoItems.map((item, i) => `${i + 1}. ${item.completed ? "✓" : "○"} ${item.text}`).join("\n");
			ctx.ui.notify(`Plan Progress:\n${list}`, "info");
		},
	});

	pi.registerCommand("done", {
		description: "Mark plan steps as done up to the given step (default: the current step)",
		handler: async (args, ctx) => {
			if (!executionMode || todoItems.length === 0) {
				ctx.ui.notify("No plan is being executed", "info");
				return;
			}
			const requested = args.match(/\d+/)?.[0];
			const last = requested ? Number(requested) : todoItems.find((t) => !t.completed)?.step;
			for (const item of todoItems) {
				if (last !== undefined && item.step <= last) item.completed = true;
			}

			if (todoItems.every((t) => t.completed)) {
				completePlan(ctx);
			} else {
				updateStatus(ctx);
				persistState();
			}
		},
	});

	pi.registerShortcut(Key.ctrlAlt("p"), {
		description: "Toggle plan mode",
		handler: async (ctx) => togglePlanMode(ctx),
	});

	pi.on("tool_execution_end", async (event) => {
		if (planModeEnabled && event.toolName === TOOL_SEARCH) {
			pi.setActiveTools(getPlanModeTools(pi.getActiveTools()));
		}
	});

	pi.on("tool_call", async (event) => {
		if (!planModeEnabled || isPlanModeTool(event.toolName)) return;
		return { block: true, reason: `Plan mode allows read-only tools only; ${event.toolName} is not read-only` };
	});

	pi.on("context", async (event) => {
		if (planModeEnabled) return;

		return {
			messages: event.messages.filter((m) => {
				const { customType } = m as { customType?: string };
				return customType !== "plan-mode-context" && customType !== "plan-execution-context";
			}),
		};
	});

	pi.on("before_agent_start", async () => {
		if (planModeEnabled) {
			return {
				message: {
					customType: "plan-mode-context",
					content: `[PLAN MODE ACTIVE]
You are in plan mode - a read-only exploration mode for safe code analysis.

Restrictions:
- Only read-only tools are available
- \`tool_search\` loads only read-only matches, such as Linear read tools

Ask the user clarifying questions when needed.

Create a detailed numbered plan under a "Plan:" header:

Plan:
1. **Short title**: description
2. **Short title**: description
...

Do NOT attempt to make changes - just describe what you would do.
Do not execute the plan until the execute message arrives.`,
					display: false,
				},
			};
		}
	});

	function syncDoneTags(message: AgentMessage, ctx: ExtensionContext): boolean {
		if (!executionMode || todoItems.length === 0 || !isAssistantMessage(message)) return false;
		const before = todoItems.filter((t) => t.completed).length;
		markCompletedSteps(getTextContent(message), todoItems);
		const changed = todoItems.filter((t) => t.completed).length !== before;
		if (changed) updateStatus(ctx);
		return changed;
	}

	let unsavedProgress = false;
	pi.on("message_update", async (event, ctx) => {
		if (syncDoneTags(event.message, ctx)) unsavedProgress = true;
	});
	pi.on("message_end", async (event, ctx) => {
		if (syncDoneTags(event.message, ctx) || unsavedProgress) {
			unsavedProgress = false;
			persistState();
		}
	});

	function lastAssistantMessage(ctx: ExtensionContext): AssistantMessage | undefined {
		const entry = ctx.sessionManager
			.getBranch()
			.findLast((e) => e.type === "message" && isAssistantMessage(e.message as AgentMessage));
		return entry?.type === "message" ? (entry.message as AssistantMessage) : undefined;
	}

	// Not agent_end: pi may still retry or run queued messages after it.
	pi.on("agent_settled", async (event, ctx) => {
		if (event.aborted) return;
		if (executionMode && todoItems.length > 0) {
			if (todoItems.every((t) => t.completed)) completePlan(ctx);
			return;
		}

		if (!planModeEnabled || !ctx.hasUI) return;

		// Only prompt when the last message has a plan, not on follow-up answers.
		const lastAssistant = lastAssistantMessage(ctx);
		const extracted = lastAssistant ? extractTodoItems(getTextContent(lastAssistant)) : [];
		if (extracted.length === 0) return;
		todoItems = extracted;
		persistState();

		const todoListText = todoItems.map((t, i) => `${i + 1}. ☐ ${t.text}`).join("\n");
		const canHandOff = pi.getAllTools().some((t) => t.name === CREW_SPAWN);
		const choice = await ctx.ui.select("Plan mode - what next?", [
			"Execute the plan (track progress)",
			...(canHandOff ? [HAND_OFF_CHOICE] : []),
			"Stay in plan mode",
			"Refine the plan",
		]);

		if (choice === HAND_OFF_CHOICE) {
			const steps = todoItems.map((t, i) => `${i + 1}. ${t.text}`).join("\n");
			planModeEnabled = false;
			todoItems = [];
			restoreNormalModeTools();
			updateStatus(ctx);
			persistState();
			pi.sendMessage(
				{
					customType: "plan-mode-hand-off",
					content: `Hand the plan to a subagent with \`${CREW_SPAWN}\` instead of executing it here. Pick a short name, and make the task a self-contained brief: the steps below plus the context from this conversation they depend on.\n\nSteps:\n${steps}`,
					display: true,
				},
				{ triggerTurn: true, deliverAs: "followUp" },
			);
		} else if (choice?.startsWith("Execute")) {
			const firstTodoItem = todoItems[0];
			if (!firstTodoItem) return;

			planModeEnabled = false;
			executionMode = true;
			restoreNormalModeTools();
			updateStatus(ctx);
			persistState();

			// One message, so the step list never arrives without the tagging instructions.
			const execMessage = `Execute the plan.

Steps:
${todoListText}

Start with: ${firstTodoItem.text}
${DONE_TAG_INSTRUCTIONS}`;
			pi.sendMessage(
				{ customType: "plan-mode-execute", content: execMessage, display: true },
				{ triggerTurn: true, deliverAs: "followUp" },
			);
		} else if (choice === "Refine the plan") {
			const refinement = await ctx.ui.editor("Refine the plan:", "");
			if (refinement?.trim()) {
				pi.sendUserMessage(refinement.trim(), { deliverAs: "followUp" });
			}
		}
	});

	pi.on("session_start", async (_event, ctx) => {
		// Also fires for /new, /resume and /fork.
		const wasPlanMode = planModeEnabled;
		const previousTools = toolsBeforePlanMode;
		planModeEnabled = false;
		executionMode = false;
		todoItems = [];
		toolsBeforePlanMode = undefined;
		unsavedProgress = false;

		if (pi.getFlag("plan") === true) {
			planModeEnabled = true;
		}

		const entries = ctx.sessionManager.getEntries();

		const planModeEntry = entries
			.filter((e: { type: string; customType?: string }) => e.type === "custom" && e.customType === "plan-mode")
			.pop() as { data?: PlanModeState } | undefined;

		if (planModeEntry?.data) {
			planModeEnabled = planModeEntry.data.enabled ?? planModeEnabled;
			todoItems = planModeEntry.data.todos ?? todoItems;
			executionMode = planModeEntry.data.executing ?? executionMode;
			toolsBeforePlanMode = planModeEntry.data.toolsBeforePlanMode ?? toolsBeforePlanMode;
		}

		// Ignore [DONE:n] tags from previous plans.
		const isResume = planModeEntry !== undefined;
		if (isResume && executionMode && todoItems.length > 0) {
			let executeIndex = -1;
			for (let i = entries.length - 1; i >= 0; i--) {
				const entry = entries[i] as { type: string; customType?: string };
				if (entry.customType === "plan-mode-execute") {
					executeIndex = i;
					break;
				}
			}

			const messages: AssistantMessage[] = [];
			for (let i = executeIndex + 1; i < entries.length; i++) {
				const entry = entries[i];
				if (
					entry.type === "message" &&
					"message" in entry &&
					isAssistantMessage(entry.message as AgentMessage)
				) {
					messages.push(entry.message as AssistantMessage);
				}
			}
			const allText = messages.map(getTextContent).join("\n");
			markCompletedSteps(allText, todoItems);
		}

		if (planModeEnabled) {
			// Don't snapshot the previous session's read-only set as the "normal" tools.
			if (wasPlanMode && toolsBeforePlanMode === undefined) toolsBeforePlanMode = previousTools;
			enablePlanModeTools();
		} else if (wasPlanMode) {
			// Previous session left the read-only tool set active.
			toolsBeforePlanMode = previousTools;
			restoreNormalModeTools();
		}
		installEditor(ctx);
		updateStatus(ctx);
	});
}
