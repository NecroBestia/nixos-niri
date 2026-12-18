// necro.go-cost — restores a visible session cost for flat-rate OpenCode Go.
//
// Why: since OpenCode 2.2.0 the cost reported by the provider is authoritative
// and a reported zero is final (packages/core/src/session/usage.ts). OpenCode Go
// bills against a subscription, so the gateway answers `usage.cost = 0` while
// still returning the real list price in `usage.opencode.list_cost` (and the
// amount charged to the plan in `usage.opencode.allowance`). OpenCode never
// reads those two fields, so the sidebar/prompt footer keep "$0".
//
// This plugin rewrites `usage.cost` in the gateway response to `list_cost`
// (default) or `allowance`, restoring the pre-2.2 "$X spent" figure. It leaves
// responses that already carry a positive cost untouched.
//
// Options: { "mode": "list" | "allowance" }  (default: "list")
//   list       -> dollars at the model's list price (what the old estimate showed)
//   allowance  -> dollars counted against the Go plan's monthly limit

const positive = (value) =>
  typeof value === "number" && Number.isFinite(value) && value > 0

// Chat Completions carries `usage` at the top level; the Responses API
// (events such as `response.completed`) nests it under `response.usage`.
function usageBlocks(payload) {
  if (!payload || typeof payload !== "object") return []
  const blocks = []
  if (payload.usage && typeof payload.usage === "object") blocks.push(payload.usage)
  if (payload.response?.usage && typeof payload.response.usage === "object") {
    blocks.push(payload.response.usage)
  }
  return blocks
}

function applyUsage(payload, mode) {
  let changed = false
  for (const usage of usageBlocks(payload)) {
    const opencode = usage.opencode
    if (!opencode) continue

    // A real charge is authoritative: do not replace it.
    if (typeof usage.cost === "number" && usage.cost > 0) continue

    const value = mode === "allowance" ? opencode.allowance : opencode.list_cost
    if (!positive(value)) continue

    usage.cost = value
    changed = true
  }
  return changed
}

const headerBag = (headers) => {
  const bag = new Headers(headers)
  // The body length/encoding may change after our edit.
  bag.delete("content-length")
  bag.delete("content-encoding")
  return bag
}

function rewriteJsonText(text, mode) {
  try {
    const json = JSON.parse(text)
    return applyUsage(json, mode) ? JSON.stringify(json) : undefined
  } catch {
    return undefined
  }
}

function rewriteSseLine(line, mode) {
  const eol = line.endsWith("\r\n") ? "\r\n" : line.endsWith("\n") ? "\n" : ""
  const body = eol ? line.slice(0, -eol.length) : line
  const colon = body.indexOf(":")
  if (colon === -1 || body.slice(0, colon) !== "data") return line

  const separator = body[colon + 1] === " " ? " " : ""
  const value = body.slice(colon + 1 + separator.length)
  if (value === "" || value === "[DONE]") return line

  let json
  try {
    json = JSON.parse(value)
  } catch {
    return line
  }
  if (!applyUsage(json, mode)) return line

  return `${body.slice(0, colon + 1)}${separator}${JSON.stringify(json)}${eol}`
}

export default {
  id: "necro.go-cost",

  async setup(ctx) {
    const mode = ctx.options?.mode === "allowance" ? "allowance" : "list"

    await ctx.session.hook(
      "http.response",
      async (event) => {
        const response = event.response
        if (!response?.body) return

        const contentType = response.headers.get("content-type") ?? ""

        // Non-streaming completions/titles: buffered JSON.
        if (contentType.includes("application/json")) {
          const text = await response.text()
          const rewritten = rewriteJsonText(text, mode)
          if (rewritten === undefined) {
            event.response = new Response(text, {
              status: response.status,
              statusText: response.statusText,
              headers: headerBag(response.headers),
            })
            return
          }
          event.response = new Response(rewritten, {
            status: response.status,
            statusText: response.statusText,
            headers: headerBag(response.headers),
          })
          return
        }

        // Streaming completions: rewrite the final `usage` event in place.
        if (!contentType.includes("text/event-stream")) return

        const decoder = new TextDecoder()
        const encoder = new TextEncoder()
        let buffer = ""

        const stream = response.body.pipeThrough(
          new TransformStream({
            transform(chunk, controller) {
              buffer += decoder.decode(chunk, { stream: true })
              let newline
              while ((newline = buffer.indexOf("\n")) !== -1) {
                const line = buffer.slice(0, newline + 1)
                buffer = buffer.slice(newline + 1)
                controller.enqueue(encoder.encode(rewriteSseLine(line, mode)))
              }
            },
            flush(controller) {
              buffer += decoder.decode()
              if (buffer) controller.enqueue(encoder.encode(rewriteSseLine(buffer, mode)))
            },
          }),
        )

        event.response = new Response(stream, {
          status: response.status,
          statusText: response.statusText,
          headers: headerBag(response.headers),
        })
      },
      { providerID: "opencode-go" },
    )
  },
}
