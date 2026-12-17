extends RefCounted

# Called by the scene only after its own controls have declined the input.
# free_photo() latches developing synchronously, then waits for the render.
# Do not play the local release sound for an unavailable / in-flight shot.
static func take(host:Node)->bool:
	if not host or not host.get("captured") or host.get("developing"):return false
	if not host.has_method("free_photo"):return false
	host.free_photo()
	return host.get("developing")==true
