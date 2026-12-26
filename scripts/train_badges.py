"""Rebuild the small offline badge silhouette autoencoder. Training only, numpy 2.0.2."""
from pathlib import Path
import json
import numpy as np

rng = np.random.default_rng(913)
# Normalised right half-widths, sampled top to bottom. Original shield, wing and crest designs.
families = [
    [[.0,.92,.9,.82,.76,.51,.0],[.5,.83,1,.96,.72,.34,.0],[1,.95,.94,.74,.62,.42,0]],
    [[.1,.5,1,.56,.36,.26,0],[0,.96,.72,.46,.61,.36,.05],[.74,1,.63,.77,.51,.19,.0]],
    [[0,.59,.91,1,.92,.67,0],[.47,.88,1,.92,.91,.83,.56],[.12,.67,.85,.86,.78,.66,.0]]
]
base = np.array(families).reshape(-1,7)
designs = []
for group in families:
    group = np.array(group)
    designs.extend(rng.dirichlet([.7,.7,.7],256)@group)
x=np.clip(np.array(designs)+rng.normal(0,.036,(768,7)),0,1)
w=[rng.normal(0,.36,(a,b)) for a,b in [(7,3),(3,12),(12,7)]]
b=[np.zeros(t.shape[1]) for t in w]
m=[0. for _ in range(6)]
v=m.copy()
def predict(x):
    z=np.tanh(x@w[0]+b[0])
    h=np.tanh(z@w[1]+b[1])
    return z,h,1/(1+np.exp(-(h@w[2]+b[2])))
for i in range(1,2201):
    z,h,y=predict(x)
    out=(y-x)*y*(1-y)
    dh=out@w[2].T*(1-h*h)
    dz=dh@w[1].T*(1-z*z)
    grads=[x.T@dz,z.T@dh,h.T@out,dz.sum(0),dh.sum(0),out.sum(0)]
    for k,par in enumerate(w+b):
        m[k]=.9*m[k]+.1*grads[k]
        v[k]=.999*v[k]+.001*grads[k]**2
        par-=.012*m[k]/(1-.9**i)/(np.sqrt(v[k]/(1-.999**i))+1e-8)
print("Training RMSE",np.mean((y-x)**2)**.5)
params=[predict(base)[0],w[1],b[1],w[2],b[2]]
(Path(__file__).resolve().parents[1]/'game/assets/badges.json').write_text(json.dumps([p.round(6).tolist() for p in params])+'\n')
