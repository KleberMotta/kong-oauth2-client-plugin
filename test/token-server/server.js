const http = require("http");

let issuedTokens = 0;
let lastRequest = null;

function sendJson(res, statusCode, payload) {
  const body = JSON.stringify(payload, null, 2);
  res.writeHead(statusCode, {
    "content-type": "application/json",
    "content-length": Buffer.byteLength(body),
  });
  res.end(body);
}

function parseClientCredentials(req, params) {
  const authorization = req.headers.authorization || "";

  if (authorization.startsWith("Basic ")) {
    const decoded = Buffer.from(authorization.slice(6), "base64").toString(
      "utf8"
    );
    const separatorIndex = decoded.indexOf(":");

    return {
      auth_method: "client_secret_basic",
      client_id: decoded.slice(0, separatorIndex),
      client_secret: decoded.slice(separatorIndex + 1),
    };
  }

  return {
    auth_method: "client_secret_post",
    client_id: params.get("client_id"),
    client_secret: params.get("client_secret"),
  };
}

const server = http.createServer((req, res) => {
  if (req.method === "POST" && req.url === "/token") {
    let rawBody = "";

    req.on("data", (chunk) => {
      rawBody += chunk;
    });

    req.on("end", () => {
      const params = new URLSearchParams(rawBody);
      const credentials = parseClientCredentials(req, params);

      lastRequest = {
        method: req.method,
        path: req.url,
        grant_type: params.get("grant_type"),
        scope: params.get("scope"),
        auth_method: credentials.auth_method,
        client_id: credentials.client_id,
      };

      if (params.get("grant_type") !== "client_credentials") {
        return sendJson(res, 400, {
          error: "unsupported_grant_type",
          error_description: "expected client_credentials",
        });
      }

      if (
        credentials.client_id !== "demo-client" ||
        credentials.client_secret !== "demo-secret"
      ) {
        return sendJson(res, 401, {
          error: "invalid_client",
          error_description: "bad client credentials",
        });
      }

      issuedTokens += 1;

      return sendJson(res, 200, {
        access_token: `demo-token-${issuedTokens}`,
        token_type: "Bearer",
        expires_in: 5,
        scope: params.get("scope") || "",
      });
    });

    return;
  }

  if (req.method === "GET" && req.url === "/stats") {
    return sendJson(res, 200, {
      issued_tokens: issuedTokens,
      last_request: lastRequest,
    });
  }

  if (req.method === "POST" && req.url === "/reset") {
    issuedTokens = 0;
    lastRequest = null;
    return sendJson(res, 200, { ok: true });
  }

  return sendJson(res, 404, { message: "not found" });
});

server.listen(3001, () => {
  console.log("mock token server listening on :3001");
});
