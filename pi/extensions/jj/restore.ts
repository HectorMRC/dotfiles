import { defineTool } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import { jjWithLog } from "../lib/jj/run.ts";
import { exactlyOne } from "../lib/tool-params.ts";
import { filesets, repository, repositoryPath } from "./params.ts";

export default defineTool({
	name: "jj-restore",
	label: "jj restore",
	description:
		'Restore files in a revision from another revision. Defaults to restoring `@` from its parent, i.e. discarding working-copy changes. To undo a revision\'s changes use `from: "X-", into: "X"`. Set exactly one of `filesets` or `all`.',
	annotations: { destructiveHint: true },
	parameters: Type.Object({
		from: Type.Optional(Type.String()),
		into: Type.Optional(Type.String()),
		filesets,
		all: Type.Optional(Type.Boolean({ description: "Restore every file" })),
		repository,
	}),
	execute: (_id, p, signal, _u, ctx) => {
		exactlyOne(p, ["filesets", "all"]);
		const args = ["restore"];
		if (p.from) args.push("--from", p.from);
		if (p.into) args.push("--into", p.into);
		return jjWithLog(
			[...args, ...(p.filesets ?? [])],
			repositoryPath(ctx.cwd, p.repository),
			signal,
		);
	},
});
