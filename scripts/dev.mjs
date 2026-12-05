import http from 'node:http';
import app from '../dist/server/index.js';
import {createMemoryBucket} from './memory-bucket.mjs';

const env = {BUCKET:createMemoryBucket()};
const port = Number(process.env.PORT || (process.argv.includes('--port') && process.argv[process.argv.indexOf('--port') + 1]) || 3000);

http.createServer(async (incoming,outgoing) => {
  try {
    const chunks = [];
    for await (const chunk of incoming) chunks.push(chunk);
    const request = new Request('http://localhost' + incoming.url,{
      method:incoming.method,
      headers:{...incoming.headers,'oai-authenticated-user-id':'preview-user'},
      body:['GET','HEAD'].includes(incoming.method) ? undefined : Buffer.concat(chunks),
    });
    const response = await app.fetch(request,env);
    outgoing.writeHead(response.status,Object.fromEntries(response.headers));
    outgoing.end(Buffer.from(await response.arrayBuffer()));
  } catch {
    outgoing.writeHead(500);
    outgoing.end('Preview error');
  }
}).listen(port,'0.0.0.0');
