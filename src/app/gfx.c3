module emulator::app::gfx;

import sdl3;

struct GfxCtx
{
	SdlWindow* window;
	SdlRenderer* renderer;
	SdlEvent event;
	SdlTexture* texture;
}

fn GfxCtx* GfxCtx.init(GfxCtx* self, SdlWindow* window, SdlRenderer* renderer, uint width, uint height)
{
	self.window = window;
	self.renderer = renderer;
	self.texture = sdl3::createTexture(self.renderer, sdl3::SdlPixelFormat.RGBA8888, sdl3::SdlTextureAccess.STREAMING, (int)width, (int)height);

	if (self.texture == null) {
		sdl3::logError((int)sdl3::SdlLogCategory.APPLICATION, "Failed to create texture");
		self.destroy();
		return null;
	}

	return self;
}

fn void GfxCtx.clear(GfxCtx* self)
{
	sdl3::setRenderTarget(self.renderer, self.texture);
	sdl3::setRenderDrawColor(self.renderer, 0, 0, 0, 255);
	sdl3::renderClear(self.renderer);
	sdl3::setRenderTarget(self.renderer, null);
}

fn void GfxCtx.putpixel(GfxCtx* self, int x, int y, SdlColor color){
	sdl3::setRenderTarget(self.renderer, self.texture);
	sdl3::setRenderDrawColor(self.renderer, color.r, color.g, color.b, color.a);
	sdl3::renderPoint(self.renderer, x, y);
	sdl3::setRenderTarget(self.renderer, null);
}

fn void GfxCtx.update(GfxCtx* self)
{
	sdl3::setRenderTarget(self.renderer, null);
	sdl3::renderTexture(self.renderer, self.texture, null, null);
	sdl3::renderPresent(self.renderer);
}

fn void GfxCtx.destroy(GfxCtx* self)
{
	if (self.texture != null) {
		sdl3::destroyTexture(self.texture);
		self.texture = null;
	}
	free(self);
}