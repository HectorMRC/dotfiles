import type { ExtensionContext } from "@earendil-works/pi-coding-agent";
import { agentId } from "./paths.ts";

export const CAPTAIN = "captain";
export const CUSTOM_TYPE = "crew";

export interface Crew {
	role: "captain" | "subagent";
	name: string;
	// Set once the session has joined the crew of a jj repository.
	id?: string;
	repo?: string;
	// For subagents.
	captainId?: string;
	readOnly?: boolean;
	ctx?: ExtensionContext;
}

export function fromEnv(): Crew {
	const id = process.env.PI_CREW_ID;
	const name = process.env.PI_CREW_NAME;
	const captainId = process.env.PI_CREW_CAPTAIN_ID;
	const readOnly = process.env.PI_CREW_READ_ONLY === "1";
	if (id && name && captainId) return { role: "subagent", id, name, captainId, readOnly };
	return { role: "captain", name: CAPTAIN };
}

export function requireJoined(crew: Crew): { id: string; repo: string } {
	if (!crew.id || !crew.repo) throw new Error("This session is not part of a crew; it needs a jj repository.");
	return { id: crew.id, repo: crew.repo };
}

export function idOf(crew: Crew, name: string): string {
	const { id, repo } = requireJoined(crew);
	if (name === CAPTAIN) return crew.role === "captain" ? id : (crew.captainId as string);
	return agentId(repo, name);
}
