import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import { text } from "../lib/tool-result.ts";
import { send } from "./socket.ts";
import { CAPTAIN, type Crew, idOf } from "./state.ts";

// Both roles can message any agent of the crew, except read-only subagents.
export function registerSend(pi: ExtensionAPI, crew: Crew, promptGuidelines: string[]) {
	pi.registerTool({
		name: "crew_send",
		label: "Crew send",
		description: `Send a message to another agent of the crew: \`${CAPTAIN}\` or a subagent name. It reaches that agent's model after its current turn, or right away with \`urgent\`.`,
		promptGuidelines,
		parameters: Type.Object({
			to: Type.String({ description: `\`${CAPTAIN}\` or a subagent name` }),
			message: Type.String(),
			urgent: Type.Optional(Type.Boolean({ description: "Deliver before its next model call" })),
		}),
		async execute(_id, p) {
			if (p.to === crew.name) throw new Error("That is this agent.");
			// Otherwise a reviewer reading hostile content could make a writable subagent act.
			if (crew.readOnly && p.to !== CAPTAIN) {
				throw new Error(`A read-only subagent can only message \`${CAPTAIN}\`.`);
			}
			await send(idOf(crew, p.to), { type: "message", from: crew.name, text: p.message, urgent: p.urgent });
			return text(`Sent to "${p.to}".`);
		},
	});
}

export default function (pi: ExtensionAPI, crew: Crew, promptGuidelines: string[]) {
	pi.registerTool({
		name: "crew_report",
		label: "Crew report",
		description: `Tell \`${CAPTAIN}\` the task is done, with a summary of what changed and anything left open.`,
		promptGuidelines,
		parameters: Type.Object({ summary: Type.String() }),
		async execute(_id, p) {
			await send(idOf(crew, CAPTAIN), { type: "report", from: crew.name, text: p.summary });
			return text("Reported to the captain.");
		},
	});
}
