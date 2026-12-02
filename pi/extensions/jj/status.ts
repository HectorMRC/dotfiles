import { defineTool } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import { jj } from "../lib/jj/run.ts";
import { READ_ONLY } from "../lib/tool-result.ts";
import { repository, repositoryPath } from "./params.ts";

export default defineTool({
	name: "jj-status",
	label: "jj status",
	description:
		"Show jj (jujutsu) working copy status. Also snapshots the working copy, which auto-tracks new files into the colocated git tree so nix flake evaluation can see them.",
	annotations: READ_ONLY,
	parameters: Type.Object({ repository }),
	execute: (_id, p, signal, _u, ctx) =>
		jj(["status"], repositoryPath(ctx.cwd, p.repository), signal),
});
