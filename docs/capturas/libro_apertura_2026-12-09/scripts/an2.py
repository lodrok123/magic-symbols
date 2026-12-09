import numpy as np
f=np.load("faces.npy")
x,y,z=f[:,0],f[:,1],f[:,2]; col=f[:,3:6]; n=f[:,6:9]
lum=col.mean(1)
print("lum pct",np.percentile(lum,[5,25,50,75,95]))
def sl(name,mask):
    yy=y[mask]; l=lum[mask]
    print(name,mask.sum())
    bins=np.arange(-0.075,0.0751,0.01)
    for a,b in zip(bins[:-1],bins[1:]):
        k=(yy>=a)&(yy<b)
        if k.sum(): print(f"  y[{a:+.3f},{b:+.3f}) n={k.sum():4d} lum={l[k].mean():.2f} r-b={ (col[mask][k][:,0]-col[mask][k][:,2]).mean():.2f}")
for xv in(-0.12,0,0.12):
    sl(f"x~{xv}",abs(x-xv)<0.012)
for zv in(0,0.12,-0.12):
    sl(f"z~{zv}",abs(z-zv)<0.012)
