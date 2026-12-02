import { defineTool } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import { defaultWorkspaceRoot, pathFor } from "../lib/jj/paths.ts";
import { jj } from "../lib/jj/run.ts";
import { READ_ONLY, text } from "../lib/tool-result.ts";
import { repository, repositoryPath } from "./params.ts";

export default defineTool({
	name: "jj-workspace-list",
	label: "jj workspace list",
	description: "List the jj workspaces of this repository with their paths.",
	annotations: READ_ONLY,
	parameters: Type.Object({ repository }),
	async execute(_id, p, signal, _u, ctx) {
		const cwd = repositoryPath(ctx.cwd, p.repository);
		const result = await jj(["workspace", "list"], cwd, signal);
		const root = await defaultWorkspaceRoot(cwd, signal);
		const lines = result.content[0].text
			.split("\n")
			.filter(Boolean)
			.map((line) => {
				let path: string;
				try {
					path = pathFor(root, line.split(/[\s:]/, 1)[0]);
				} catch {
					path = "?";
				}
				return `${line}\n    ${path}`;
			});
		return text(lines.join("\n"));
	},
});
