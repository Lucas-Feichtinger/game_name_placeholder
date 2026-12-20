// heads and shoulders for the people, soldiers and gods; the face looks to +z
#pragma once
#include "sdf.h"
static const F TURN=-.34f,HS=1.25f;                        // everyone looks a little to the left, into the light
static const V HC={0,3.5f,0};                              // the middle of the head
static inline V hl(V p){return ry((p-HC)*(1/HS),TURN);}    // world -> head
static F face(V q,F jaw=1){                                // jaw: 1 a man's, .9 a woman's
  F d=smin(ell(q-v(0,3.6f,-1.2f),v(10.2f,10.4f,11.2f)),ell(q-v(0,-4.2f,1.8f),v(8*jaw,9.4f,8.2f)),3.5f);
  F ax=fabsf(q.x);d=smin(d,ell(q-v(0,3.9f,9),v(6.8f,1.2f,1.8f)),1.3f);d=smax(d,-ell(v(ax-4.2f,q.y-1.3f,q.z-11.6f),v(3,1.9f,2.3f)),1);
  d=smin(d,ell(v(ax-4.6f,q.y+3.1f,q.z-7.2f),v(3,2.6f,2.4f)),1.6f);d=smin(d,cap(q,v(0,2.4f,10),v(0,-2.2f,12.4f),1.1f,1.8f*jaw),.9f);d=smin(d,sph(v(ax-1.6f,q.y+2.6f,q.z-11),1.1f),.5f);
  d=smin(d,ell(q-v(0,-6.4f,9.2f),v(2.9f,1.3f,1.2f)),.6f);d=smin(d,ell(q-v(0,-11.4f,6.8f),v(3.3f*jaw,2.2f,2.4f)),1.4f);
  return q.x>0?smin(d,ell(q-v(10,-.2f,-.6f),v(1.3f,3,2)),.5f):d;}
static F neck(V p){return cap(p,v(.4f,-4,-2),v(0,-19,-4),6.6f,7.6f);}
static F chest(V p,F g=0){F ax=fabsf(p.x);F d=smin(cap(p,v(-15.5f,-25,-4),v(15.5f,-25,-4),7.6f+g),ell(p-v(0,-38,-2),v(19+g,17+g,11+g)),5);return smin(d,cap(v(ax,p.y,p.z),v(21.5f,-27,-4),v(25,-45,-2),6.2f+g),3);}
// a shell of hair over the skull: open in front below the hair line, open under the ears
static F hair(V q,F g=1.5f,F line=7.4f,F low=-4,F back=-1){F d=ell(q-v(0,4,-1.6f),v(10.2f+g,10.4f+g,11.2f+g));F fro=mx(q.y-line+fabsf(q.x)*.12f,0);F open=q.z>back+mx(0,fabsf(q.x)-7.5f)*.9f?line-q.y+mx(0,-(q.y-line))*0:low-q.y;return smax(d,open,1.1f);}
static inline F strands(V q,F k=1){return (ns(v(q.x*1.5f*k,q.y*.3f,q.z*1.2f*k))-.5f);}
#define HEAD auto H=[&](F d,int m,int k){s(d*HS*.85f,m,k);};V q=hl(p);
