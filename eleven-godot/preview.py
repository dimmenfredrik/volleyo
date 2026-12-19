"""Prepare a single-threaded Godot web build for Pages' file size limit."""
from pathlib import Path
import gzip,sys,subprocess
root=Path(sys.argv[1])
engine=root/'index.wasm'
data=subprocess.check_output(['gzip','-6','-nc',engine])
chunks=[data[i:i+720000] for i in range(0,len(data),720000)]
for i,chunk in enumerate(chunks):
    (root/f'runtime-{i:02}').write_bytes(chunk)
js=root/'index.js'
body=js.read_text()
assert 'return fetch(file).then' in body
js.write_text(body.replace('return fetch(file).then','''const request = file.endsWith('.wasm') ?
            Promise.all(Array.from({length:COUNT}, async (_, i) => {
                const res = await fetch('runtime-'+String(i).padStart(2,'0'));
                if(!res.ok) throw Error('Missing engine part '+i);
                return res.arrayBuffer();
            })).then(parts=>new Response(new Blob(parts).stream().pipeThrough(new DecompressionStream('gzip')),
                {headers:{'Content-Type':'application/wasm'}}))
            : fetch(file);
        return request.then'''.replace('COUNT',str(len(chunks)))))
engine.unlink()
