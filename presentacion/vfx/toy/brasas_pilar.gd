extends MultiMeshInstance3D
# Añadir al escenario al comenzar el apagado. Llamar a avanzar con suelta del exterior.
const N = 54
var emitidas := 0
var alto := 4.0
var radio := 0.68
var reloj := 0.0
var rng := RandomNumberGenerator.new()
var datos := []
func _ready():
    rng.seed = 71192
    var q := QuadMesh.new()
    var mat := ShaderMaterial.new()
    mat.shader = Shader.new()
    mat.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
varying float edad;
void vertex(){
    edad=INSTANCE_CUSTOM.x;
    vec2 tam=vec2(0.146,0.252)*INSTANCE_CUSTOM.y*(1.0-0.60*edad);
    float a=INSTANCE_CUSTOM.z+edad*1.45;
    vec2 p=VERTEX.xy*tam;
    POSITION=PROJECTION_MATRIX*(MODELVIEW_MATRIX[3]+vec4(mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p,0.0,0.0));
}
void fragment(){
    float d=length((UV-0.5)*2.0);
    float brillo=1.0-smoothstep(0.13,0.54,d);
    ALBEDO=mix(vec3(1.55,0.23,0.012),vec3(2.2,1.55,0.39),brillo*(1.0-edad));
    ALPHA=(brillo+0.30*(1.0-smoothstep(0.1,1.0,d)))*(1.0-smoothstep(0.48,1.0,edad));
}
"""
    mat.render_priority=5
    q.material=mat
    multimesh=MultiMesh.new()
    multimesh.transform_format=MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data=true
    multimesh.mesh=q
    multimesh.instance_count=N
    multimesh.visible_instance_count=0
    multimesh.custom_aabb=AABB(Vector3(-radio-3,-1,-radio-3),Vector3(6+2*radio,alto+4,6+2*radio))
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func avanzar(frente:float):
    while emitidas<N and (emitidas+0.5)/N < frente:
        var h=(emitidas+0.5)/N
        var a=rng.randf()*TAU
        var dir=Vector3(cos(a),0,sin(a))
        var origen=dir*radio*rng.randf_range(0.64,1.0)+Vector3.UP*alto*clamp(h+rng.randf_range(-0.04,0.04),0.04,0.90)
        var v=dir*rng.randf_range(0.56,1.68)+Vector3.UP*rng.randf_range(0.52,1.65)
        datos.append([reloj,origen,v,rng.randf_range(0.42,0.92),rng.randf_range(0.65,1.25),a])
        emitidas+=1
func _process(delta):
    reloj+=delta
    if reloj>=1.0 and emitidas<N: avanzar(1.0)
    var i=0
    for b in datos:
        var t=reloj-b[0]
        var e=t/b[3]
        if e>=1.0: continue
        var p=b[1]+b[2]*t+Vector3(0.13*sin(7*t+b[5])*e,-0.48*t*t,0.08*cos(6*t)*e)
        multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
        multimesh.set_instance_custom_data(i,Color(e,b[4],b[5],1))
        i+=1
    multimesh.visible_instance_count=i
    if emitidas==N and i==0: queue_free()
