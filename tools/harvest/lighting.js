import * as T from 'three';
import { FullScreenQuad } from 'three/addons/postprocessing/Pass.js';

// Orthographic depth is linear. Opposite samples cancel the slope of flat
// surfaces, leaving a short, soft shadow where two surfaces meet.
export function lighting(renderer) {
  const gl = renderer.getContext();
  const hdr = renderer.extensions.has('EXT_color_buffer_float');
  const target = new T.WebGLRenderTarget(1,1,{
    type: hdr ? T.HalfFloatType : T.UnsignedByteType,
    depthTexture: new T.DepthTexture(1,1,T.UnsignedIntType),
    samples: Math.min(4,gl.getParameter(gl.MAX_SAMPLES)),
  });
  const uniforms = {
    picture: {value:target.texture},
    depthMap: {value:target.depthTexture},
    pixel: {value:new T.Vector2()},
    worldWidth: {value:1},
    depthRange: {value:1},
    focus: {value:24},
  };
  const post=new FullScreenQuad(new T.ShaderMaterial({
    uniforms,depthTest:false,depthWrite:false,
    vertexShader:`
      varying vec2 vUv;
      void main(){
        vUv = uv;
        gl_Position = vec4(position,1.);
      }
    `,
    fragmentShader:`
      varying vec2 vUv;
      uniform sampler2D picture, depthMap;
      uniform vec2 pixel;
      uniform float worldWidth,depthRange,focus;
      float depth(vec2 st) {return texture2D(depthMap,st).x*depthRange;}
      float sampleGap(vec2 at,float z,float radius){
        float d=z-depth(at);
        float slope=d/sqrt(d*d+radius*radius);
        return slope * (1.-smoothstep(.05,.53,abs(d)));
      }
      void main(){
        vec4 center=texture2D(picture,vUv);
        float d=distance(vUv,vec2(.47,.65))/.85;
        vec3 sky=mix(vec3(.57,.67,.63),vec3(.32,.47,.47),clamp(d/.52,0.,1.));
        sky=mix(sky,vec3(.142,.263,.295),smoothstep(.52,.9,d));
        if(center.a < .001) {gl_FragColor=vec4(sky,1.); return;}
        float z=depth(vUv);
        vec3 linear=center.rgb/center.a;
        float ao=0.;
        vec2 ray=vec2(.849,.528);
        mat2 turn=mat2(-.73737,.67549,-.67549,-.73737);
        vec2 texel=pixel/(worldWidth*pixel.x);
        float blur=smoothstep(.6,4.,abs(z-focus))*(1.-smoothstep(3.7,9.,worldWidth));
        float bokeh=blur*.022;
        float mass=1.;
        vec3 light=linear;
        for(int i=0;i<12;i++) {
          float s=(float(i)+.46)/12.;
          float r=.011+.265*s*s;
          vec2 offset=texel*ray*r;
          float gap=sampleGap(vUv+offset,z,r)+sampleGap(vUv-offset,z,r);
          ao+=max(gap-.082,0.);
          if(blur>.02) {
            vec2 shift=sqrt(s)*bokeh*texel*ray;
            vec4 a=texture2D(picture,vUv+shift);
            vec4 b=texture2D(picture,vUv-shift);
            light+=a.rgb+b.rgb;
            mass+=a.a+b.a;
          }
          ray=turn*ray;
        }
        float shade=1.-min(.59,ao*.068);
        linear=mix(linear,light/mass,smoothstep(.01,.3,blur));
        linear*=mix(shade,1.,blur*.36);
        linear+=vec3(.004,.006,.009);
        gl_FragColor=vec4(linear,center.a);
        #include <tonemapping_fragment>
        gl_FragColor.rgb=mix(gl_FragColor.rgb,linear,.44);
        gl_FragColor.rgb=mix(gl_FragColor.rgb,vec3(dot(gl_FragColor.rgb,vec3(.27,.54,.19))),.055);
        #include <colorspace_fragment>
        gl_FragColor=vec4(mix(sky,gl_FragColor.rgb,center.a),1.);
      }`,
  }));
  const size=new T.Vector2();
  return function draw(scene,camera) {
    renderer.getDrawingBufferSize(size);
    target.setSize(size.x,size.y);
    uniforms.pixel.value.set(1/size.x,1/size.y);
    uniforms.depthRange.value=camera.far-camera.near;
    uniforms.focus.value=24-camera.near;
    uniforms.worldWidth.value=(camera.right-camera.left)/camera.zoom;
    renderer.setRenderTarget(target);
    renderer.render(scene,camera);
    renderer.setRenderTarget(null);
    post.render(renderer);
  };
}
