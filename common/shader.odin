package common

import "core:strconv"
import "core:mem"
import "core:math/linalg"
import "core:fmt"
import "core:os"
import "core:strings"
import gl "vendor:OpenGL"


Shader_Material :: struct {
	ambient, diffuse, specular : linalg.Vector3f32,
	shininess: f32
}

Shader_Material_Map :: struct {
	diffuse,specular, emmision : i32,
	shininess: f32
}

Shader_Light :: struct {
	position, ambient, diffuse, specular : linalg.Vector3f32
}

Shader_Directional_Light :: struct {
	direction, ambient, diffuse, specular : linalg.Vector3f32
}

Shader_Positional_Light :: struct {
	position, ambient, diffuse, specular : linalg.Vector3f32,
	constant, linear, quadratic : f32
}

Shader_Spotlight :: struct {
	position,direction, ambient, diffuse, specular : linalg.Vector3f32,
	constant, linear, quadratic, outerCutOff, cutOff : f32
}


set_bool :: proc(program: u32, name: string, value: bool) {
	nameC := strings.clone_to_cstring(name)
	defer delete(nameC)
	gl.Uniform1i(gl.GetUniformLocation(program, nameC), 1 if value else 0)
}
set_int :: proc(program: u32, name: string, value: i32) {
	nameC := strings.clone_to_cstring(name)
	defer delete(nameC)
	gl.Uniform1i(gl.GetUniformLocation(program, nameC), value)
}
set_float :: proc(program: u32, name: string, value: f32) {
	nameC := strings.clone_to_cstring(name)
	defer delete(nameC)
	gl.Uniform1f(gl.GetUniformLocation(program, nameC), value)
}
set_matrix4f32 :: proc(program: u32, name: string, value: ^linalg.Matrix4f32) {
	nameC := strings.clone_to_cstring(name)
	defer delete(nameC)
	gl.UniformMatrix4fv(gl.GetUniformLocation(program, nameC), 1, gl.FALSE, raw_data(value))
}
set_vec3 :: proc(program: u32, name: string, value: ^linalg.Vector3f32) {
	nameC := strings.clone_to_cstring(name)
	defer delete(nameC)
	gl.Uniform3fv(gl.GetUniformLocation(program, nameC), 1, raw_data(value))
}

set_material :: proc(program: u32, value:^Shader_Material, base: string = "material") {
	set_vec3(program,strings.concatenate({base, ".ambient"}   , context.temp_allocator), &value.ambient)
	set_vec3(program, strings.concatenate({base, ".diffuse"}  ,  context.temp_allocator),   &value.diffuse)
	set_vec3(program, strings.concatenate({base, ".specular"} ,  context.temp_allocator),   &value.specular)
	set_float(program,strings.concatenate({base, ".shininess"},  context.temp_allocator),  value.shininess)
}

set_material_map :: proc(program: u32, value:^Shader_Material_Map, base: string = "material") {
	set_int(program, strings.concatenate({base, ".diffuse"}  ,  context.temp_allocator),   value.diffuse)
	set_int(program, strings.concatenate({base, ".specular"} ,  context.temp_allocator),   value.specular)
	set_int(program, strings.concatenate({base, ".emmision"}  ,  context.temp_allocator),   value.emmision)
	set_float(program,strings.concatenate({base, ".shininess"},  context.temp_allocator),  value.shininess)

}

set_light :: proc(program: u32, value:^Shader_Light, base: string = "light") {
	set_vec3(program,strings.concatenate({base, ".ambient"}   , context.temp_allocator), &value.ambient)
	set_vec3(program, strings.concatenate({base, ".diffuse"}  ,  context.temp_allocator),   &value.diffuse)
	set_vec3(program, strings.concatenate({base, ".specular"} ,  context.temp_allocator),   &value.specular)
	set_vec3(program,strings.concatenate({base, ".position"},  context.temp_allocator),  &value.position)
}

set_directional_light :: proc(program: u32, value: ^Shader_Directional_Light, base: string = "light") {
	set_vec3(program,strings.concatenate({base, ".ambient"}   , context.temp_allocator), &value.ambient)
	set_vec3(program, strings.concatenate({base, ".diffuse"}  ,  context.temp_allocator),   &value.diffuse)
	set_vec3(program, strings.concatenate({base, ".specular"} ,  context.temp_allocator),   &value.specular)
	set_vec3(program,strings.concatenate({base, ".direction"},  context.temp_allocator),  &value.direction)
}

set_positional_light :: proc(program: u32, value:^Shader_Positional_Light, base: string = "light") {
	set_vec3(program,strings.concatenate({base, ".ambient"}   , context.temp_allocator), &value.ambient)
	set_vec3(program, strings.concatenate({base, ".diffuse"}  ,  context.temp_allocator),   &value.diffuse)
	set_vec3(program, strings.concatenate({base, ".specular"} ,  context.temp_allocator),   &value.specular)
	set_vec3(program,strings.concatenate({base, ".position"},  context.temp_allocator),  &value.position)

	set_float(program,strings.concatenate({base, ".constant"},  context.temp_allocator),  value.constant)
	set_float(program,strings.concatenate({base, ".linear"},  context.temp_allocator),  value.linear)
	set_float(program,strings.concatenate({base, ".quadratic"},  context.temp_allocator),  value.quadratic)
}

set_arr_pos_light :: proc(program: u32, value:^[]Shader_Positional_Light, base: string = "pointLights") {
	for &light, i in value {
		buf: [32]u8
		i_rep := strconv.write_int(buf[:], i64(i), 10)
		set_positional_light(program, &light, strings.concatenate({base, "[", i_rep, "]"}))
	}
}

set_spotlight :: proc(program: u32, value:^Shader_Spotlight, base: string = "light") {
	set_vec3(program,strings.concatenate({base, ".ambient"}   , context.temp_allocator), &value.ambient)
	set_vec3(program, strings.concatenate({base, ".diffuse"}  ,  context.temp_allocator),   &value.diffuse)
	set_vec3(program, strings.concatenate({base, ".specular"} ,  context.temp_allocator),   &value.specular)
	set_vec3(program,strings.concatenate({base, ".position"},  context.temp_allocator),  &value.position)
	set_vec3(program,strings.concatenate({base, ".direction"},  context.temp_allocator),  &value.direction)

	set_float(program,strings.concatenate({base, ".constant"},  context.temp_allocator),  value.constant)
	set_float(program,strings.concatenate({base, ".linear"},  context.temp_allocator),  value.linear)
	set_float(program,strings.concatenate({base, ".quadratic"},  context.temp_allocator),  value.quadratic)

	set_float(program,strings.concatenate({base, ".cutOff"},  context.temp_allocator),  value.cutOff)
	set_float(program,strings.concatenate({base, ".outerCutOff"},  context.temp_allocator),  value.outerCutOff)

}

compile_prog :: proc(vertex_path, fragment_path: string) -> (id: u32, err: os.Error) {
	vertex_data := os.read_entire_file_from_path(vertex_path, context.allocator) or_return
	defer delete(vertex_data)
	fragment_data := os.read_entire_file_from_path(fragment_path, context.allocator) or_return
	defer delete(fragment_data)

	vertx_id, ok_v := gl.compile_shader_from_source(string(vertex_data), .VERTEX_SHADER)
	if (!ok_v) {
		error, _ := gl.get_last_error_message()
		fmt.printf("Error for vertex: %s", error)
		return 0, .Invalid_File
	}
	fragment_id, ok_f := gl.compile_shader_from_source(string(fragment_data), .FRAGMENT_SHADER)
	if (!ok_f) {
		error, _ := gl.get_last_error_message()
		fmt.printf("Error for fragment: %s", error)
		return 0, .Invalid_File
	}
	program_id := gl.CreateProgram()
	gl.AttachShader(program_id, vertx_id)
	gl.AttachShader(program_id, fragment_id)
	gl.LinkProgram(program_id)
	gl.DeleteShader(vertx_id)
	gl.DeleteShader(fragment_id)

	return program_id, nil
}
