/* Integration regression: run the real game script, actual HTML ID inventory,
   event handlers, requestAnimationFrame scheduler and renderer API calls. */
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const root = path.resolve(__dirname,'../dist');
const html = fs.readFileSync(path.join(root,'index.html'),'utf8');
const nodes = new Map(), frames = [], errors = [];
let now = 0, draws = 0, failDrawing = false;
const gl = new Proxy({}, {get(_,key){
  if(key==='getShaderParameter'||key==='getProgramParameter')return()=>true;
  if(key==='getAttribLocation')return()=>0;
  if(key==='drawArrays')return()=>{draws++;if(failDrawing)throw Error('Simulated GPU interruption')};
  return key.toUpperCase()===key ? 1 : ()=>({});
}});
class Element {
  constructor(id){this.id=id;this.style={setProperty(){}};this.children=[];this.events={};this.query=new Map();this.width=0;this.height=0;this.value='';let cs=new Set();this.classList={add:(...x)=>x.forEach(k=>cs.add(k)),remove:(...x)=>x.forEach(k=>cs.delete(k)),contains:k=>cs.has(k),toggle:(k,v)=>v===undefined?(cs.has(k)?cs.delete(k):cs.add(k)):(v?cs.add(k):cs.delete(k))}}
  addEventListener(k,fn){this.events[k]=fn}
  click(){this.events.click?.();this.onclick?.()}
  append(el){this.children.push(el)}
  remove(){}
  set innerHTML(value){this._html=value;for(const m of value.matchAll(/\bid="([^"]+)"/g)){if(!nodes.has(m[1]))nodes.set(m[1],new Element(m[1]))}}
  get innerHTML(){return this._html}
  querySelector(k){if(!this.query.has(k))this.query.set(k,new Element(k));return this.query.get(k)}
  getContext(){return gl}
  getBoundingClientRect(){return {left:0,top:70,width:400,height:490}}
}
for(const m of html.matchAll(/\bid="([^"]+)"/g)) nodes.set(m[1],new Element(m[1]));
const document={getElementById:id=>nodes.get(id)||null,createElement:()=>new Element(),addEventListener(){}};
const context=vm.createContext({document,window:{},navigator:{},localStorage:{getItem(){return null},setItem(){}},performance:{now:()=>now},requestAnimationFrame:fn=>frames.push(fn),innerWidth:400,innerHeight:800,devicePixelRatio:1,setTimeout(){},console:{error:(...args)=>errors.push(args),log:console.log},Math});
const run=s=>vm.runInContext(s,context);
vm.runInContext(fs.readFileSync(path.join(root,'game.js'),'utf8'),context);
function tick(ms=200){assert.equal(frames.length,1,'One live frame callback must remain queued');now+=ms;frames.shift()(now)}
tick();assert.ok(draws>0,'Home scene rendered');
const before=draws;
nodes.get('career').click();
for(let i=0;i<15;i++)tick();
assert.equal(errors.length,0,'Rendering should not fail when transitioning from title to game');
assert.ok(draws>before,'Gameplay scene should draw after Career starts');
assert.equal(run('state'),'playing');
assert.ok(run('remaining')<73,'Shift timer should count down');
assert.equal(run('lanes[0][0].ready'),true,'First customer should arrive');
assert.equal(nodes.get('timer').textContent,'01:12');
assert.equal(nodes.get('stations').children[0].querySelector('small').textContent,run('drinks[lanes[0][0].drink].name'));
const drink=run('lanes[0][0].drink');
nodes.get('stations').children[0].click();
nodes.get('recipes').children[drink].click();
assert.equal(run('served'),1);
assert.ok(run('points')>=100);
const prior=run('remaining');
failDrawing=true;tick();assert.equal(errors.length,1);
failDrawing=false;tick();assert.ok(run('remaining')<prior,'Renderer error must not stop the timer');
nodes.get('scene').events.webglcontextrestored();tick();assert.equal(run('rendererReady'),true);
nodes.get('pause').click();const paused=run('remaining');tick();assert.equal(run('remaining'),paused);
nodes.get('resume').click();tick();assert.ok(run('remaining')<paused);
console.log('PASS: real HTML IDs, title-to-Career transition, countdown, customer arrival, correct order, render fault recovery and pause/resume.');
