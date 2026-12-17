from pathlib import Path
import base64,json
p=Path(__file__).resolve().parents[1] / 'build/cinematico/web'
html=(p/'index.html').read_text()
def data(f): return base64.b64encode(f.read_bytes()).decode()
for f in p.glob('*.png'):
 html=html.replace('"'+f.name+'"','"data:image/png;base64,'+data(f)+'"')
files={f.name:data(f) for f in p.iterdir() if f.name!='index.js' and f.suffix in ['.pck','.wasm','.js']}
js="""<script>
const files=FILES;
const links={};
for (const [name,b64] of Object.entries(files)){
 const bytes=Uint8Array.fromBase64?Uint8Array.fromBase64(b64):Uint8Array.from(atob(b64), c=>c.charCodeAt(0));
 const type=name.endsWith('wasm')?'application/wasm':name.endsWith('.js')?'text/javascript':'application/octet-stream';
 links[name]=URL.createObjectURL(new Blob([bytes],{type}));
 delete files[name];
}
function localFile(path){return links[String(path).split('/').pop()]||path}
const nativeFetch=window.fetch.bind(window);
window.fetch=(path,options)=>nativeFetch(localFile(path),options);
if(window.Worklet){
 const add=Worklet.prototype.addModule;
 Worklet.prototype.addModule=function(path,opts){return add.call(this,localFile(path),opts)}
}
</script>""".replace('FILES',json.dumps(files))
html=html.replace('<script src="index.js"></script>',js+'<script>'+ (p/'index.js').read_text().replace('</script>',r'<\/script>')+'</script>')
(p.parent / 'Tove-Cine.html').write_text(html)
