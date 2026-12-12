#!/usr/bin/env python3
"""Converts the app's USDZ planet models into the web app's GLB files.

Run again only when a model in Orrery/Resources/Models changes, from the repository root:

    python3 -m venv /tmp/usd && /tmp/usd/bin/pip install usd-core numpy pillow
    /tmp/usd/bin/python web/scripts/convert-models.py Orrery/Resources/Models web/public/models

Each model is a textured mesh (Saturn adds two ring meshes). Textures wider than
2048px are scaled down, which takes the set from about 15 MB to under 4 MB.
"""
import sys, os, io, json, struct, zipfile
import numpy as np
from PIL import Image
from pxr import Usd, UsdGeom, UsdShade

src, out = sys.argv[1], sys.argv[2]
MAXW = 2048

for name in ['Mercury','Venus','Earth','Mars','Jupiter','Saturn','Uranus','Neptune']:
    f = os.path.join(src, name + '.usdz')
    stage = Usd.Stage.Open(f); z = zipfile.ZipFile(f)
    xf = UsdGeom.XformCache()
    blob = bytearray(); views=[]; accs=[]; images=[]; textures=[]; materials=[]; meshes=[]; nodes=[]; imcache={}

    def view(data, target=None):
        while len(blob) % 4: blob.append(0)
        v = {'buffer':0,'byteOffset':len(blob),'byteLength':len(data)}
        if target: v['target']=target
        blob.extend(data); views.append(v); return len(views)-1

    def acc(arr, ctype, typ, target, minmax=False):
        a = {'bufferView':view(arr.tobytes(), target),'componentType':ctype,'count':len(arr),'type':typ}
        if minmax: a['min']=arr.min(0).tolist(); a['max']=arr.max(0).tolist()
        accs.append(a); return len(accs)-1

    def texture(path, alpha=False):
        key=(path,alpha)
        if key in imcache: return imcache[key]
        im = Image.open(io.BytesIO(z.read(path)))
        if im.width > MAXW: im = im.resize((MAXW, round(im.height*MAXW/im.width)), Image.LANCZOS)
        buf = io.BytesIO()
        if alpha: im.convert('RGBA').save(buf,'PNG',optimize=True); mime='image/png'
        else: im.convert('RGB').save(buf,'JPEG',quality=85,optimize=True,progressive=True); mime='image/jpeg'
        images.append({'bufferView':view(buf.getvalue()),'mimeType':mime})
        textures.append({'source':len(images)-1,'sampler':0})
        imcache[key]=len(textures)-1; return imcache[key]

    lo = np.array([np.inf]*3); hi = -lo
    for prim in stage.Traverse():
        if not prim.IsA(UsdGeom.Mesh): continue
        m = UsdGeom.Mesh(prim)
        M = np.array(xf.GetLocalToWorldTransform(prim))  # row-vector convention
        pts = np.array(m.GetPointsAttr().Get(), dtype=np.float64)
        pts = pts @ M[:3,:3] + M[3,:3]
        nrm = np.array(m.GetNormalsAttr().Get(), dtype=np.float64) @ np.linalg.inv(M[:3,:3]).T
        nrm /= np.maximum(np.linalg.norm(nrm,axis=1,keepdims=True),1e-9)
        st = UsdGeom.PrimvarsAPI(prim).GetPrimvar('st0')
        uv = np.array(st.ComputeFlattened(), dtype=np.float32)
        counts = m.GetFaceVertexCountsAttr().Get(); idx = list(m.GetFaceVertexIndicesAttr().Get())
        assert len(uv)==len(pts)==len(nrm), (name, len(uv), len(pts), len(nrm))
        flip = np.linalg.det(M[:3,:3]) < 0
        tris=[]; o=0
        for c in counts:
            for k in range(1,c-1):
                t=(idx[o],idx[o+k],idx[o+k+1]); tris.append(t[::-1] if flip else t)
            o+=c
        uv = uv.copy(); uv[:,1] = 1-uv[:,1]
        lo=np.minimum(lo,pts.min(0)); hi=np.maximum(hi,pts.max(0))

        mat = UsdShade.MaterialBindingAPI(prim).ComputeBoundMaterial()[0]
        files={}
        for c in Usd.PrimRange(mat.GetPrim()):
            if c.IsA(UsdShade.Shader) and UsdShade.Shader(c).GetIdAttr().Get()=='UsdUVTexture':
                files[c.GetName()] = UsdShade.Shader(c).GetInput('file').Get().path
        ring = 'Ring' in str(prim.GetPath())
        gm = {'name':name+('Ring' if ring else ''),'pbrMetallicRoughness':{'baseColorTexture':{'index':texture(files['tex_base'],ring)},'metallicFactor':0.0,'roughnessFactor':0.9}}
        if 'tex_normal' in files: gm['normalTexture']={'index':texture(files['tex_normal'])}
        if ring: gm['alphaMode']='BLEND'; gm['doubleSided']=True
        materials.append(gm)
        P = acc(pts.astype(np.float32),5126,'VEC3',34962,True)
        N = acc(nrm.astype(np.float32),5126,'VEC3',34962)
        T = acc(uv,5126,'VEC2',34962)
        I = acc(np.array(tris,dtype=np.uint16).reshape(-1),5123,'SCALAR',34963)
        meshes.append({'primitives':[{'attributes':{'POSITION':P,'NORMAL':N,'TEXCOORD_0':T},'indices':I,'material':len(materials)-1}]})
        nodes.append({'mesh':len(meshes)-1,'name':gm['name']})
    while len(blob)%4: blob.append(0)
    g={'asset':{'version':'2.0','generator':'orrery-usdz-to-glb'},'scene':0,'scenes':[{'nodes':list(range(len(nodes)))}],
       'nodes':nodes,'meshes':meshes,'materials':materials,'textures':textures,'images':images,
       'samplers':[{'wrapS':10497,'wrapT':10497,'magFilter':9729,'minFilter':9987}],
       'accessors':accs,'bufferViews':views,'buffers':[{'byteLength':len(blob)}]}
    j=json.dumps(g,separators=(',',':')).encode(); j+=b' '*((4-len(j)%4)%4)
    with open(os.path.join(out,name.lower()+'.glb'),'wb') as h:
        h.write(struct.pack('<III',0x46546C67,2,12+8+len(j)+8+len(blob)))
        h.write(struct.pack('<II',len(j),0x4E4F534A)); h.write(j)
        h.write(struct.pack('<II',len(blob),0x004E4942)); h.write(bytes(blob))
    print(name, os.path.getsize(os.path.join(out,name.lower()+'.glb'))//1024,'KB', 'size', (hi-lo).round(1), 'center', ((hi+lo)/2).round(2))
