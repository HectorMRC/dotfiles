import { rm } from "node:fs/promises";
import { createConnection, createServer, type Server, type Socket } from "node:net";
import { ensureDir, runtimeDir, socketPath } from "./paths.ts";
import { markSticky } from "./registry.ts";

export type Message =
	| { type: "ping" }
	| { type: "message"; from: string; text: string; urgent?: boolean }
	| { type: "report"; from: string; text: string }
	| { type: "settled"; from: string }
	| { type: "waiting"; from: string; title?: string }
	| { type: "resumed"; from: string }
	| { type: "stop"; from: string };

export interface Reply {
	ok: boolean;
	error?: string;
}

const TIMEOUT_MS = 5000;

function readLine(socket: Socket, onLine: (line: string) => void) {
	let buffer = "";
	let done = false;
	socket.setEncoding("utf8");
	socket.on("data", (chunk: string) => {
		if (done) return;
		buffer += chunk;
		const end = buffer.indexOf("\n");
		if (end < 0) return;
		done = true;
		onLine(buffer.slice(0, end));
	});
}

export function send(id: string, message: Message, timeoutMs = TIMEOUT_MS): Promise<void> {
	return new Promise((resolve, reject) => {
		const socket = createConnection(socketPath(id));
		const timer = setTimeout(() => {
			socket.destroy();
			reject(new Error(`"${id}" did not answer within ${timeoutMs} ms.`));
		}, timeoutMs);
		socket.on("error", (error: NodeJS.ErrnoException) => {
			clearTimeout(timer);
			const down = error.code === "ENOENT" || error.code === "ECONNREFUSED";
			reject(down ? new Error(`"${id}" is not running.`) : error);
		});
		socket.on("connect", () => socket.write(`${JSON.stringify(message)}\n`));
		let replied = false;
		socket.on("close", () => {
			clearTimeout(timer);
			if (!replied) reject(new Error(`"${id}" closed the connection without answering.`));
		});
		readLine(socket, (line) => {
			replied = true;
			clearTimeout(timer);
			socket.end();
			let reply: Reply;
			try {
				reply = JSON.parse(line) as Reply;
			} catch {
				return reject(new Error(`Invalid reply from "${id}".`));
			}
			if (reply.ok) resolve();
			else reject(new Error(`"${id}" refused: ${reply.error}`));
		});
	});
}

export async function isRunning(id: string): Promise<boolean> {
	return send(id, { type: "ping" }, 1000).then(
		() => true,
		() => false,
	);
}

export async function listen(id: string, handle: (message: Message) => Promise<void> | void): Promise<Server> {
	const path = socketPath(id);
	if (await isRunning(id)) throw new Error(`Another agent is already running as "${id}".`);
	await ensureDir(runtimeDir());
	await rm(path, { force: true });

	const server = createServer((socket) => {
		socket.on("error", () => socket.destroy());
		readLine(socket, async (line) => {
			let reply: Reply = { ok: true };
			try {
				await handle(JSON.parse(line) as Message);
			} catch (error) {
				reply = { ok: false, error: (error as Error).message };
			}
			socket.end(`${JSON.stringify(reply)}\n`);
		});
	});
	await new Promise<void>((resolve, reject) => {
		server.once("error", reject);
		server.listen(path, () => {
			server.off("error", reject);
			resolve();
		});
	});
	await markSticky(path);
	return server;
}

export async function close(server: Server, id: string): Promise<void> {
	await new Promise<void>((resolve) => server.close(() => resolve()));
	await rm(socketPath(id), { force: true });
}
