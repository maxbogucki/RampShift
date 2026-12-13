"""Validate GLB buffers, triangle indices, material assignments and dimensions."""
from pathlib import Path
from struct import unpack_from
import json
import math
import hashlib
source=hashlib.sha256(Path("modeling/airframe.py").read_bytes()).hexdigest()
dimensions={}
for name in ['freighter','atlas','airframe_shadow','atlas_shadow']:
    blob = Path(name+'.glb').read_bytes()
    magic,version,size,n,kind=unpack_from('<4sIIII',blob,0)
    assert magic==b'glTF' and version==2 and size==len(blob) and kind==0x4E4F534A
    doc=json.loads(blob[20:20+n])
    assert len(doc['meshes'])==1
    assert any(node.get('extras',{}).get('airframe_sha256')==source for node in doc['nodes']), name+' needs regeneration'
    assert all('uri' not in i for i in doc['buffers'])
    lower=[100.]*3
    upper=[-100.]*3
    triangles=0
    for primitive in doc['meshes'][0]['primitives']:
        assert primitive.get('mode',4)==4
        points=doc['accessors'][primitive['attributes']['POSITION']]
        if doc['materials'][primitive['material']]['name']=='afb8bf':
            assert points['componentType']==5126 and points['type']=='VEC3'
            view=doc['bufferViews'][points['bufferView']]
            start=20+n+8+view.get('byteOffset',0)+points.get('byteOffset',0)
            xyz=[unpack_from('<3f',blob,start+j*view.get('byteStride',12)) for j in range(points['count'])]
            heights=[p[1] for p in xyz]
            assert min(heights)>4.28 and max(heights)<=4.32001
            crowns={(round(x,3),round(z,3)) for x,y,z in xyz if abs(y-4.32)<.00001}
            assert crowns=={(i*.25,round(j*.31,3)) for i in range(-6,7) for j in range(-6,7)}
            print(name,len(crowns),'bearing contacts on pallet plane')
        index=doc['accessors'][primitive['indices']]
        bv=doc['bufferViews'][index['bufferView']]
        base=20+n+8+bv.get('byteOffset',0)+index.get('byteOffset',0)
        fmt={5121:'B',5123:'H',5125:'I'}[index['componentType']]
        ix=unpack_from('<%d%s'%(index['count'],fmt),blob,base)
        assert max(ix)<points['count'] and len(ix)%3==0
        triangles+=len(ix)//3
        for i in range(3):
            lower[i]=min(lower[i],points['min'][i])
            upper[i]=max(upper[i],points['max'][i])
    extents=[round(b-a,2) for a,b in zip(lower,upper)]
    print(name,extents,triangles,'triangles',len(doc['materials']),'materials')
    dimensions[name]=extents
    assert all(math.isfinite(d) and 10<d<60 for d in extents)
    if name=='freighter':
        assert abs(extents[0]-54.94)<.01 and abs(extents[2]-47.57)<.01
    if name=='atlas': assert extents==[48.0,15.74,50.43]
    if 'shadow' not in name:
        assert {'afb8bf','535e6c'}<={m['name'] for m in doc['materials']}
        assert triangles<130000 and len(doc['materials'])<=10
    else:
        assert triangles<3000
for asset,shadow in [('freighter','airframe_shadow'),('atlas','atlas_shadow')]:
    assert all(abs(a-b)<.04 for a,b in zip(dimensions[asset],dimensions[shadow]))
print("PASS aircraft mesh bounds")
