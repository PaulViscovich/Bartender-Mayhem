// Compress the Godot engine so static sites can serve it below their per-file limit.
// The preloader transparently decompresses the fetched wasm before instantiation.
const fs = require('node:fs');
const path = require('node:path');
const zlib = require('node:zlib');
const dir=process.argv[2];
const wasmPath=path.join(dir,'index.wasm');
const wasm=fs.readFileSync(wasmPath);
const gz=zlib.gzipSync(wasm,{level:9});
if(gz.length>=25*1024*1024)throw new Error('Compressed Godot WASM exceeds the static hosting asset limit');
fs.writeFileSync(path.join(dir,'index.wasm.gz'),gz);
let html=fs.readFileSync(path.join(dir,'index.html'),'utf8');
const script=`<script>
(() => {
 const nativeFetch=window.fetch.bind(window);
 window.fetch=async (resource,init) => {
  const url=new URL(typeof resource==='string'||resource instanceof URL?resource:resource.url,location.href);
  if(!url.pathname.endsWith('/index.wasm'))return nativeFetch(resource,init);
  url.pathname+='.gz';
  const response=await nativeFetch(url,init);
  if(!response.ok)throw new Error('Game engine download failed: '+response.status);
  const bytes=new Uint8Array(await response.arrayBuffer());
  const stream=new Blob([bytes]).stream();
  const body=(bytes[0]===0x1f&&bytes[1]===0x8b)?stream.pipeThrough(new DecompressionStream('gzip')):stream;
  return new Response(body,{headers:{'Content-Type':'application/wasm','Content-Length':'${wasm.length}'}});
 };
})();
</script>`;
html=html.replace('</head>',script+'\n</head>');
fs.writeFileSync(path.join(dir,'index.html'),html);
fs.unlinkSync(wasmPath);
console.log('Godot engine:',wasm.length,'bytes; compressed:',gz.length,'bytes');
