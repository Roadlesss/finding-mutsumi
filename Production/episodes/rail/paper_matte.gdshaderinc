// Both the printed foil and the dialogue portrait use the same despill.
// Only the translucent contour is processed. Preserve dark hair and teal gems.
vec3 paper_matte(vec3 tint, float contour) {
	float clean = max(tint.r, tint.b);
	float spill = max(tint.g - clean * 1.032 - 0.002, 0.);
	vec3 base = tint + vec3(0.16,-1.,0.12) * spill;
	return mix(tint,base,clamp(contour,0.,1.));
}
