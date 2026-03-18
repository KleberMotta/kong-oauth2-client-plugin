const http = require("http");

function sendJson(res, statusCode, payload) {
  const body = JSON.stringify(payload, null, 2);
  res.writeHead(statusCode, {
    "content-type": "application/json",
    "content-length": Buffer.byteLength(body),
  });
  res.end(body);
}

const server = http.createServer((req, res) => {
  const payload = {
    method: req.method,
    path: req.url,
    authorization: req.headers.authorization || null,
  };

  if (req.url === "/unauthorized") {
    return sendJson(res, 401, {
      ...payload,
      message: "forced upstream 401",
    });
  }

  return sendJson(res, 200, payload);
});

server.listen(3000, () => {
  console.log("mock upstream listening on :3000");
});
