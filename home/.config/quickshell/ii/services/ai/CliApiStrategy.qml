import QtQuick
import qs.modules.common.functions as CF

/**
 * Chat through a locally logged-in CLI instead of an HTTP API, so a subscription pays for it:
 * - cli: "claude" runs `claude -p` (Claude Pro/Max login), "codex" runs `codex exec` (ChatGPT login).
 * The runner in Ai.qml writes a curl script; finalizeScriptContent swaps it for the CLI call.
 * The CLIs keep no history here, so each request sends the whole conversation as one prompt.
 */
ApiStrategy {
    id: root
    property string cli: "claude"
    property var pending: null

    function buildEndpoint(model: AiModel): string { return "" }

    function buildRequestData(model: AiModel, messages, systemPrompt: string, temperature: real, tools: list<var>, filePath: string) {
        const turns = messages.filter(m => m.role === "user" || m.role === "assistant");
        const last = turns.length > 0 ? turns[turns.length - 1].rawContent : "";
        let prompt = last;
        if (turns.length > 1) {
            const history = turns.slice(0, -1)
                .map(m => `${m.role === "user" ? "User" : "Assistant"}: ${m.rawContent}`)
                .join("\n\n");
            prompt = `Conversation so far:\n\n${history}\n\nReply to the user's latest message:\n\n${last}`;
        }
        if (filePath && filePath.length > 0) prompt += `\n\n(Attached file: ${filePath})`;
        root.pending = { model: model.model, systemPrompt: systemPrompt, prompt: prompt };
        return {};
    }

    function buildAuthorizationHeader(apiKeyEnvVarName: string): string { return "" }

    function finalizeScriptContent(scriptContent: string): string {
        const q = s => `'${CF.StringUtils.shellSingleQuoteEscape(s)}'`;
        const p = root.pending;
        // Scratch working dir: neither CLI sees a project folder
        // claude and codex live in ~/.local/bin, which isn't on the PATH Hyprland hands to Quickshell
        let script = "#!/usr/bin/env bash\nexport PATH=\"$HOME/.local/bin:$PATH\"\nmkdir -p /tmp/quickshell/ai/cwd && cd /tmp/quickshell/ai/cwd || exit 1\n";
        if (root.cli === "claude") {
            // No tools, no user/project settings (so no hooks or plugins), no MCP servers, no saved session
            script += `printf '%s' ${q(p.prompt)} | claude -p --output-format stream-json --verbose --include-partial-messages`
                + ` --tools "" --setting-sources "" --strict-mcp-config --no-session-persistence`
                + (p.model ? ` --model ${q(p.model)}` : "")
                + ` --system-prompt ${q(p.systemPrompt)} 2>&1\n`;
        } else {
            // codex exec has no system prompt flag: the instructions lead the prompt.
            // ponytail: read-only sandbox still lets codex read files; drop the shell tool if codex gains a flag for it
            const prompt = `Instructions:\n${p.systemPrompt}\nAnswer directly; do not run commands or read files.\n\n${p.prompt}`;
            script += `printf '%s' ${q(prompt)} | codex exec --json --skip-git-repo-check --ephemeral -s read-only`
                + (p.model ? ` -m ${q(p.model)}` : "")
                + ` - 2>&1\n`;
        }
        return script;
    }

    function append(message, text) {
        message.content += text;
        message.rawContent += text;
    }

    function parseResponseLine(line, message) {
        let data;
        try {
            data = JSON.parse(line);
        } catch (e) {
            // Not JSON: an error or notice from the CLI (not logged in, missing binary...)
            if (line.trim().length > 0 && !line.startsWith("Reading additional input")) append(message, line + "\n");
            return {};
        }
        if (root.cli === "claude") {
            if (data.type === "stream_event" && data.event?.type === "content_block_delta" && data.event.delta?.type === "text_delta") {
                append(message, data.event.delta.text);
            } else if (data.type === "result") {
                if (data.is_error) append(message, `\n\n**Error**: ${data.result ?? data.subtype}`);
                const u = data.usage ?? {};
                const input = (u.input_tokens ?? 0) + (u.cache_read_input_tokens ?? 0) + (u.cache_creation_input_tokens ?? 0);
                return { finished: true, tokenUsage: { input: input, output: u.output_tokens ?? -1, total: input + (u.output_tokens ?? 0) } };
            }
        } else {
            if (data.type === "item.completed" && data.item?.type === "agent_message") {
                append(message, (message.content.length > 0 ? "\n\n" : "") + data.item.text);
            } else if (data.type === "error" || data.type === "turn.failed") {
                append(message, `\n\n**Error**: ${data.message ?? data.error?.message ?? JSON.stringify(data)}`);
            } else if (data.type === "turn.completed") {
                const u = data.usage ?? {};
                return { finished: true, tokenUsage: { input: u.input_tokens ?? -1, output: u.output_tokens ?? -1, total: (u.input_tokens ?? 0) + (u.output_tokens ?? 0) } };
            }
        }
        return {};
    }

    function reset() { root.pending = null }
}
