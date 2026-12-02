import { readFile, realpath, stat } from "node:fs/promises";
import { basename, dirname, join, resolve } from "node:path";
import { jjOutput } from "./run.ts";

export const DEFAULT_WORKSPACE = "default";

// No `..`, which revsets such as `<name>@` would read as a range.
const NAME = /^(?!.*\.\.)[A-Za-z0-9][A-Za-z0-9._-]*$/;

export async function workspaceRoot(cwd: string, signal?: AbortSignal): Promise<string> {
	return realpath(await jjOutput(["workspace", "root"], cwd, signal));
}

// A secondary workspace's `.jj/repo` is a file holding the path of the default workspace's `.jj/repo` directory.
export async function defaultWorkspaceRoot(cwd: string, signal?: AbortSignal): Promise<string> {
	const root = await workspaceRoot(cwd, signal);
	const repo = join(root, ".jj", "repo");
	if ((await stat(repo)).isDirectory()) return root;
	const target = resolve(join(root, ".jj"), (await readFile(repo, "utf8")).trim());
	return realpath(dirname(dirname(target)));
}

export function validateWorkspaceName(name: string): string {
	if (!NAME.test(name)) {
		throw new Error(`Invalid workspace name "${name}": use letters, digits, ".", "_" or "-", without "..".`);
	}
	return name;
}

export function pathFor(defaultRoot: string, name: string): string {
	if (name === DEFAULT_WORKSPACE) return defaultRoot;
	validateWorkspaceName(name);
	return join(dirname(defaultRoot), `${basename(defaultRoot)}.workspaces`, name);
}

export async function workspacePath(cwd: string, name: string, signal?: AbortSignal): Promise<string> {
	return pathFor(await defaultWorkspaceRoot(cwd, signal), name);
}

// Undefined outside a jj workspace.
export async function tryWorkspaceRoot(cwd: string, signal?: AbortSignal): Promise<string | undefined> {
	return workspaceRoot(cwd, signal).catch(() => undefined);
}

// Path of an existing workspace of `repository` other than the current one.
export async function otherWorkspace(
	repository: string,
	cwd: string,
	name: string,
	signal?: AbortSignal,
): Promise<string> {
	const path = await workspacePath(repository, name, signal);
	if (!(await exists(path))) throw new Error(`Workspace "${name}" does not exist at ${path}.`);
	if (path === (await tryWorkspaceRoot(cwd, signal))) throw new Error(`Already in workspace "${name}".`);
	return path;
}

export async function exists(path: string): Promise<boolean> {
	return stat(path).then(
		(s) => s.isDirectory(),
		() => false,
	);
}
