import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import type { Crew } from "./state.ts";

// Read-only without an annotation, or needed to report back.
const ALLOWED = new Set(["read", "ls", "grep", "find", "tool_search", "crew_send", "crew_report"]);
const TOOL_SEARCH = "tool_search";

export default function (pi: ExtensionAPI, crew: Crew) {
	if (!crew.readOnly) return;
	const allowed = (name: string) =>
		ALLOWED.has(name) || pi.getAllTools().find((t) => t.name === name)?.annotations?.readOnlyHint === true;
	const restrict = () => pi.setActiveTools(pi.getActiveTools().filter(allowed));

	pi.on("session_start", restrict);
	// `tool_search` activates the tools it loads.
	pi.on("tool_execution_end", (event) => {
		if (event.toolName === TOOL_SEARCH) restrict();
	});
	pi.on("tool_call", (event) => {
		if (allowed(event.toolName)) return undefined;
		return { block: true, reason: `This subagent is read-only; ${event.toolName} is not a read-only tool.` };
	});
}
