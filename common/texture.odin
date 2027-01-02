package common
import "core:bytes"
import gl "vendor:OpenGL"
import "core:image/jpeg"
import "core:image/png"
import img "core:image"


load_texture :: proc(path:string) -> u32 {
	img_data, err := img.load_from_file(path, {.alpha_drop_if_present})
	assert(err == nil)
	assert(img_data.channels == 3)
	id : u32
	gl.GenTextures(1, &id)
	gl.BindTexture(gl.TEXTURE_2D, id)
	gl.TexImage2D(gl.TEXTURE_2D, 0, gl.RGB, cast(i32)img_data.width, cast(i32)img_data.height, 0, gl.RGB, gl.UNSIGNED_BYTE, raw_data(bytes.buffer_to_bytes(&img_data.pixels)) )
	gl.GenerateMipmap(gl.TEXTURE_2D)
	img.destroy(img_data)

	gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE)
	gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.MIRRORED_REPEAT)
	return id
}
