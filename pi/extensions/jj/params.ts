import { Type } from "typebox";
import { resolvePath, stringOrList } from "../lib/tool-params.ts";

export const revisions = stringOrList;

export const filesets = Type.Optional(
	Type.Array(Type.String(), { description: "Limit to these filesets" }),
);

export const repository = Type.Optional(
	Type.String({
		description:
			"Run in this repository instead of the working directory; filesets are relative to it",
	}),
);

export const repositoryPath = (cwd: string, repository: string | undefined) =>
	repository ? resolvePath(cwd, repository) : cwd;
