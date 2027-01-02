package main

import cm "../common"
import gl "vendor:OpenGL"
import "vendor:glfw"
import vmem "core:mem/virtual"
import "core:math"
import "core:math/linalg"
import "base:runtime"
import "core:image/jpeg"
import "core:image/png"
import img "core:image"
import "core:bytes"

width :: 1200
height :: 800

InputState :: struct {
	camera: ^cm.FlyCamera,

	first_mouse: bool,
	last_x:      f64,
	last_y:      f64,
}

main :: proc() {
	// Initialize glfw, specify OpenGL version.
	glfw.Init()
	defer glfw.Terminate()
	glfw.WindowHint(glfw.CONTEXT_VERSION_MAJOR, 3)
	glfw.WindowHint(glfw.CONTEXT_VERSION_MINOR, 3)
	glfw.WindowHint(glfw.OPENGL_PROFILE, glfw.OPENGL_CORE_PROFILE)

	// Create render window.
	window := glfw.CreateWindow(width, height, "Learn Opengl", nil, nil)
	assert(window != nil)
	defer glfw.DestroyWindow(window)
	glfw.MakeContextCurrent(window)

	// Enable Vsync.
	glfw.SwapInterval(1)

	// Load OpenGL function pointers.
	gl.load_up_to(3, 3, glfw.gl_set_proc_address)

	// Set normalized device coords to window coords transformation.
	w, h := glfw.GetFramebufferSize(window)
	gl.Viewport(0, 0, w, h)

	// glfw camera controls
	camera := cm.INIT_CAM
	camera.position = {0,0,3}
	input := InputState{
		camera      = &camera,
		first_mouse = true,
	}

	glfw.SetWindowUserPointer(window, &input)
	glfw.SetInputMode(window, glfw.CURSOR, glfw.CURSOR_DISABLED)
	glfw.SetCursorPosCallback(window, mouse_callback)
	glfw.SetScrollCallback(window, scroll_callback)


	vertex_path, fragment_path := "./shaders/object.vert", "./shaders/object.frag"
	object_prog, prog_err := cm.compile_prog(vertex_path, fragment_path)
	assert(prog_err == nil)
	fragment_path = "./shaders/source.frag"
	light_prog, light_prog_err := cm.compile_prog(vertex_path, fragment_path)
	assert(light_prog_err == nil)

	cube_positions := []linalg.Vector3f32 {
		{ 0.0,  0.0,  0.0},
	    { 2.0,  5.0, -15.0},
	    {-1.5, -2.2, -2.5},
	    {-3.8, -2.0, -12.3},
	    { 2.4, -0.4, -3.5},
	    {-1.7,  3.0, -7.5},
	    { 1.3, -2.0, -2.5},
	    { 1.5,  2.0, -2.5},
	    { 1.5,  0.2, -1.5},
	    {-1.3,  1.0, -1.5}
	}

	vertices := [?]f32 {
	-0.5, -0.5, -0.5,  0.0,  0.0, -1.0,  0.0, 0.0,
     0.5, -0.5, -0.5,  0.0,  0.0, -1.0,  1.0, 0.0,
     0.5,  0.5, -0.5,  0.0,  0.0, -1.0,  1.0, 1.0,
     0.5,  0.5, -0.5,  0.0,  0.0, -1.0,  1.0, 1.0,
    -0.5,  0.5, -0.5,  0.0,  0.0, -1.0,  0.0, 1.0,
    -0.5, -0.5, -0.5,  0.0,  0.0, -1.0,  0.0, 0.0,

    -0.5, -0.5,  0.5,  0.0,  0.0,  1.0,  0.0, 0.0,
     0.5, -0.5,  0.5,  0.0,  0.0, 1.0,   1.0, 0.0,
     0.5,  0.5,  0.5,  0.0,  0.0, 1.0,   1.0, 1.0,
     0.5,  0.5,  0.5,  0.0,  0.0, 1.0,   1.0, 1.0,
     -0.5,  0.5,  0.5,  0.0,  0.0, 1.0,   0.0, 1.0,
     -0.5, -0.5,  0.5,  0.0,  0.0, 1.0,   0.0, 0.0,

    -0.5,  0.5,  0.5, -1.0,  0.0,  0.0,  0.0, 0.0,
    -0.5,  0.5, -0.5, -1.0,  0.0,  0.0,  1.0, 0.0,
    -0.5, -0.5, -0.5, -1.0,  0.0,  0.0,  1.0, 1.0,
    -0.5, -0.5, -0.5, -1.0,  0.0,  0.0,  1.0, 1.0,
    -0.5, -0.5,  0.5, -1.0,  0.0,  0.0,  0.0, 1.0,
    -0.5,  0.5,  0.5, -1.0,  0.0,  0.0,  0.0, 0.0,

     0.5,  0.5,  0.5,  1.0,  0.0,  0.0,  0.0, 0.0,
     0.5,  0.5, -0.5,  1.0,  0.0,  0.0,  1.0, 0.0,
     0.5, -0.5, -0.5,  1.0,  0.0,  0.0,  1.0, 1.0,
     0.5, -0.5, -0.5,  1.0,  0.0,  0.0,  1.0, 1.0,
     0.5, -0.5,  0.5,  1.0,  0.0,  0.0,  0.0, 1.0,
     0.5,  0.5,  0.5,  1.0,  0.0,  0.0,  0.0, 0.0,

    -0.5, -0.5, -0.5,  0.0, -1.0,  0.0,  0.0, 0.0,
    0.5, -0.5, -0.5,  0.0, -1.0,  0.0,  1.0, 0.0,
    0.5, -0.5,  0.5,  0.0, -1.0,  0.0,  1.0, 1.0,
    0.5, -0.5,  0.5,  0.0, -1.0,  0.0,  1.0, 1.0,
    -0.5, -0.5,  0.5,  0.0, -1.0,  0.0,  0.0, 1.0,
    -0.5, -0.5, -0.5,  0.0, -1.0,  0.0,  0.0, 0.0,

    -0.5,  0.5, -0.5,  0.0,  1.0,  0.0, 0.0, 0.0,
     0.5,  0.5, -0.5,  0.0,  1.0,  0.0, 1.0, 0.0,
     0.5,  0.5,  0.5,  0.0,  1.0,  0.0, 1.0, 1.0,
     0.5,  0.5,  0.5,  0.0,  1.0,  0.0, 1.0, 1.0,
     -0.5,  0.5,  0.5,  0.0,  1.0,  0.0, 0.0, 1.0,
     -0.5,  0.5, -0.5,  0.0,  1.0,  0.0, 0.0, 0.0,
	}
	indices := [?]u32 {
		0,1,3,
		1,2,3
	}
	object_vao, vbo, ebo: u32

	gl.GenVertexArrays(1, &object_vao)
	gl.GenBuffers(1, &vbo)
	gl.GenBuffers(1, &ebo)
	gl.BindVertexArray(object_vao)
	gl.BindBuffer(gl.ARRAY_BUFFER, vbo)
	gl.BufferData(
		gl.ARRAY_BUFFER,
		len(vertices) * size_of(f32),
		raw_data(&vertices),
		gl.STATIC_DRAW,
	)
	gl.BindBuffer(gl.ELEMENT_ARRAY_BUFFER, ebo)
	gl.BufferData(
		gl.ELEMENT_ARRAY_BUFFER,
		len(indices) * size_of(u32),
		raw_data(&indices),
		gl.STATIC_DRAW,
	)

	defer gl.DeleteVertexArrays(1, &object_vao)
	defer gl.DeleteBuffers(1, &vbo)
	defer gl.DeleteBuffers(1, &ebo)

	// position
	gl.VertexAttribPointer(0, 3, gl.FLOAT, gl.FALSE, 8 * size_of(f32), uintptr(0))
	gl.EnableVertexAttribArray(0)
	// normals
	gl.VertexAttribPointer(1, 3, gl.FLOAT, gl.FALSE, 8 * size_of(f32), uintptr(3 * size_of(f32)))
	gl.EnableVertexAttribArray(1)
	// tex cords
	gl.VertexAttribPointer(2, 2, gl.FLOAT, gl.FALSE, 8 * size_of(f32), uintptr(6 * size_of(f32)))
	gl.EnableVertexAttribArray(2)

	// lightsource Vao
	light_vao : u32
	gl.GenVertexArrays(1, &light_vao)
	gl.BindVertexArray(light_vao)
	gl.BindBuffer(gl.ARRAY_BUFFER, vbo)
	gl.VertexAttribPointer(0, 3, gl.FLOAT, gl.FALSE, 8 * size_of(f32), uintptr(0))
	gl.EnableVertexAttribArray(0)
	defer gl.DeleteVertexArrays(1, &light_vao)


	// Load Texture
	container := cm.load_texture("textures/container.png")
	spec_map := cm.load_texture("textures/container_specular.png")
	emmision_map := cm.load_texture("textures/matrix.jpg")


	// Render loop
	arena: vmem.Arena
	arena_err := vmem.arena_init_growing(&arena, 4000)
	assert(arena_err == nil)

	gl.Enable(gl.DEPTH_TEST)
	light_pos := linalg.Vector3f32{-0.2, -1, -0.3}


	gl.ActiveTexture(gl.TEXTURE0)
	gl.BindTexture(gl.TEXTURE_2D, container)

	gl.ActiveTexture(gl.TEXTURE1)
	gl.BindTexture(gl.TEXTURE_2D, spec_map)

	gl.ActiveTexture(gl.TEXTURE2)
	gl.BindTexture(gl.TEXTURE_2D, emmision_map)

	pos_colors := []linalg.Vector3f32  {
	{1.0, 0.6, 0.0},
    {1.0, 0.0, 0.0},
    {1.0, 1.0, 0.0},
    {0.2, 0.2, 1.0}
	}

	pos_lights := []cm.Shader_Positional_Light {
		{
			position= {0.7, 0.2, 2.0},
		 	ambient= {pos_colors[0][0] * 0.1, pos_colors[0][1] * 0.1, pos_colors[0][2] * 0.1},
			diffuse = pos_colors[0],
			specular = pos_colors[0],
			constant = 1,
			linear = 0.09,
			quadratic = 0.032
		},
		{
			position= {2.3, -3.3, -4.0},
			ambient= {pos_colors[1][0] * 0.1, pos_colors[1][1] * 0.1, pos_colors[1][2] * 0.1},
			diffuse = pos_colors[1],
			specular = pos_colors[1],
			constant = 1,
			linear = 0.09,
			quadratic = 0.032
		},
		{
			position= {-4.0, 2.0, -12.0},
			ambient= {pos_colors[2][0] * 0.1, pos_colors[2][1] * 0.1, pos_colors[2][2] * 0.1},
			diffuse = pos_colors[2],
			specular = pos_colors[2],
			constant = 1,
			linear = 0.09,
			quadratic = 0.032
		},
		{
			position= {0., 0., -3.0},
			ambient= {pos_colors[3][0] * 0.1, pos_colors[3][1] * 0.1, pos_colors[3][2] * 0.1},
			diffuse = pos_colors[3],
			specular = pos_colors[3],
			constant = 1,
			linear = 0.09,
			quadratic = 0.032
		}
	}

	delta_time, last_frame :f32 = 0, 0
	for !glfw.WindowShouldClose(window) {
		context.temp_allocator = vmem.arena_allocator(&arena)
		glfw.PollEvents()
		current_frame := cast(f32)glfw.GetTime();
        delta_time = current_frame - last_frame;
        last_frame = current_frame;
		process_input(window, input.camera, delta_time)

		gl.ClearColor(0.2, 0.3, 0.3, 1)
		gl.Clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT)

		look_at := cm.fly_cam_look_at(input.camera^)
		projection := linalg.matrix4_perspective_f32(math.to_radians_f32(input.camera.zoom), width / height, 0.1, 100 )



		gl.UseProgram(light_prog)
		gl.BindVertexArray(light_vao)

		light_radius: f32 = 2

		cm.set_matrix4f32(light_prog, "view", &look_at)
		cm.set_matrix4f32(light_prog, "projection", &projection)

		for &pos in pos_lights {
			trafo := linalg.matrix4_translate_f32(pos.position) * linalg.matrix4_scale_f32({0.2, 0.2, 0.2})
			cm.set_matrix4f32(light_prog, "model", &trafo)
			cm.set_matrix4f32(light_prog, "view", &look_at)
			cm.set_matrix4f32(light_prog, "projection", &projection)
			cm.set_vec3(light_prog, "cubeColor", &pos.diffuse)
			gl.DrawArrays(gl.TRIANGLES, 0,36)
		}


		gl.UseProgram(object_prog)
		gl.BindVertexArray(object_vao)

		identity := linalg.MATRIX4F32_IDENTITY

		object_material := cm.Shader_Material_Map {
			diffuse = 0,
			specular = 1,
			emmision = 2,
			shininess = 32
		}
		cm.set_material_map(object_prog, &object_material)


		fun := linalg.Vector3f32{math.sin(current_frame * 2), math.sin(current_frame * 0.7), math.sin(current_frame * 1.3) * 1.3}
		white := linalg.Vector3f32{1,1,1}

		front, _, _ := cm.fly_cam_vectors(camera)

		spotlight_params := cm.Shader_Spotlight {
			position= camera.position,
			direction = front,
			ambient = white * {0.5, 0.5, 0.5} * {0.2, 0.2, 0.2},
			diffuse = white * {0.5, 0.5, 0.5},
			specular = {1,1,1},

			constant= 1,
			linear = 0.09,
			quadratic = 0.032,

			cutOff =  math.cos_f32(math.to_radians_f32(12.5)),
			outerCutOff =  math.cos_f32(math.to_radians_f32(20.5))
			}
		cm.set_spotlight(object_prog, &spotlight_params, "spotLight")

		light_params := cm.Shader_Directional_Light {
			direction = front,
			ambient = white * {0.5, 0.5, 0.5} * {0.2, 0.2, 0.2},
			diffuse = white * {0.5, 0.5, 0.5},
			specular = {1,1,1},
		}


		cm.set_directional_light(object_prog, &light_params,"dirLight")
		cm.set_arr_pos_light(object_prog, &pos_lights)

		normal_matrix := linalg.matrix4_inverse_transpose_f32(identity)
		cm.set_matrix4f32(object_prog, "model", &identity)
		cm.set_matrix4f32(object_prog, "normalMatrix", &normal_matrix)
		cm.set_matrix4f32(object_prog, "view", &look_at)
		cm.set_matrix4f32(object_prog, "projection", &projection)
		cm.set_vec3(object_prog, "viewPos", &camera.position)

		for pos, i in cube_positions {
			model := linalg.matrix4_translate(pos) * linalg.matrix4_rotate_f32(math.to_radians_f32(20. * f32(i)), {1., 0.3, 0.5})
			cm.set_matrix4f32(object_prog, "model", &model)
			gl.DrawArrays(gl.TRIANGLES, 0,36)
		}

		// Render screen with background color.
		glfw.SwapBuffers(window)

		// Free frame allocator
		vmem.arena_free_all(&arena)
	}
}

process_input :: proc(window: glfw.WindowHandle, camera: ^cm.FlyCamera, deltaTime:f32) {
	processor := cm.fly_cam_process_keyboard
	if (glfw.GetKey(window, glfw.KEY_ESCAPE) == glfw.PRESS){
		 glfw.SetWindowShouldClose(window, true);
	}
   if (glfw.GetKey(window, glfw.KEY_W) == glfw.PRESS){
   		processor(camera, .FORWARD, deltaTime)
   }
   if (glfw.GetKey(window, glfw.KEY_A) == glfw.PRESS){
   		processor(camera, .LEFT, deltaTime)
   }
   if (glfw.GetKey(window, glfw.KEY_S) == glfw.PRESS){
   		processor(camera, .BACKWARD, deltaTime)
   }
   if (glfw.GetKey(window, glfw.KEY_D) == glfw.PRESS){
   		processor(camera, .RIGHT, deltaTime)
   }
}


mouse_callback :: proc "c"  (
	window: glfw.WindowHandle,
	x_pos: f64,
	y_pos: f64,
) {
	context = runtime.default_context()
	input := cast(^InputState)glfw.GetWindowUserPointer(window)

	if input.first_mouse {
		input.last_x = x_pos
		input.last_y = y_pos
		input.first_mouse = false
		return
	}

	x_offset := f32(x_pos - input.last_x)
	y_offset := f32(input.last_y - y_pos)

	input.last_x = x_pos
	input.last_y = y_pos

	cm.fly_cam_process_mouse_move(
		input.camera,
		x_offset,
		y_offset,
	)
}

scroll_callback :: proc "c" (
	window: glfw.WindowHandle,
	x_offset: f64,
	y_offset: f64,
) {
	context = runtime.default_context()
	input := cast(^InputState)glfw.GetWindowUserPointer(window)

	cm.fly_cam_process_mouse_scroll(
		input.camera,
		f32(y_offset),
	)
}
