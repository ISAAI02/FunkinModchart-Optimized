package modchart.backend.macros;

import haxe.ds.StringMap;
import haxe.macro.Compiler;
import haxe.macro.Context;
import haxe.macro.Expr;
import haxe.macro.Type.ClassField;

class Macro {
	public static function includeFiles() {
		Compiler.include('modchart', true, ['modchart.backend.standalone.adapters']);
		Compiler.include("modchart.backend.standalone.adapters." + haxe.macro.Context.definedValue("FM_ENGINE").toLowerCase());
	}

	// public static function buildFlxShader():Array<Field> {
	// 	final fields = Context.getBuildFields();
	// 	final pos = Context.currentPos();
	// 	fields.push({
	// 		name: "__fmIdx",
	// 		kind: FVar(macro :Null<Int>, macro null),
	// 		access: [APrivate],
	// 		pos: pos
	// 	});
	// 	return fields;
	// }

	public static function addModchartStorage():Array<Field> {
		final fields = Context.getBuildFields();
		final pos = Context.currentPos();

		for (f in fields) {
			if (f.name == 'set_visible') {
				switch (f.kind) {
					case FFun(fun):
						fun.expr = macro {
							visible = Value;
							_fmVisible = Value;

							return Value;
						};
					default:
						// do nothing
				}
			} else if (f.name == 'get_visible') {
				switch (f.kind) {
					case FFun(fun):
						fun.expr = macro {
							return _fmVisible;
						};
					default:
						// do nothing
				}
			}
		}

		// uses _z to prevent collisions with other classes
		final zField:Field = {
			name: "_z",
			access: [APublic],
			kind: FieldType.FVar(macro :Float, macro $v{0}),
			pos: pos
		};
		final visField:Field = {
			name: "_fmVisible",
			access: [APublic],
			kind: FieldType.FVar(macro :Bool, macro true),
			pos: pos
		};
		final isCodename = Context.definedValue("FM_ENGINE") == "CODENAME";
		final extraField:Field = {
			name: "_fmExtra",
			access: [APublic],
			kind: FieldType.FVar(macro :Dynamic, isCodename ? macro {} : macro null),
			pos: pos
		};

		fields.push(zField);
		fields.push(visField);
		fields.push(extraField);

		return fields;
	}

	public static function buildFlxCamera():Array<Field> {
		var fields = Context.getBuildFields();

		// idk why when i dont change the general draw items pooling system, theres so much graphic issues (with colors and uvs)
		/*
			var newField:Field = {
				name: '__fmStartTrianglesBatch',
				pos: Context.currentPos(),
				access: [APrivate],
				kind: FFun({
					args: [
						{
							name: "graphic",
							type: macro :flixel.graphics.FlxGraphic
						},
						{
							name: "blend",
							type: macro :openfl.display.BlendMode
						},
						{
							name: "shader",
							type: macro :flixel.system.FlxAssets.FlxShader
						},
						{
							name: "antialiasing",
							type: macro :Bool,
							value: macro $v{false}
						}
					],
					expr: macro {
						return getNewDrawTrianglesItem(graphic, antialiasing, true, blend, true, shader);
					},
					ret: macro :flixel.graphics.tile.FlxDrawTrianglesItem
				})
			};
			fields.push(newField);
		 */

		// for (f in fields) {
		// 	if (f.name == 'startTrianglesBatch') {
		// 		switch (f.kind) {
		// 			case FFun(fun):
		// 				// we're just removing a if statement cuz causes some color issues
		// 				fun.expr = macro {
		// 					return getNewDrawTrianglesItem(graphic, smoothing, isColored, blend #if (flixel >= "5.2.0"), hasColorOffsets, shader #end);
		// 				};
		// 			default:
		// 				// do nothing
		// 		}
		// 	}
		// }

		return fields;
	}

	public static function buildFlxDrawTrianglesItem():Array<Field> {
		var fields = Context.getBuildFields();

		// Add persistent grow-only unit colorMultiplier/colorOffset arrays (avoids per-frame alloc/fill
		// and avoids toggling gl.disableVertexAttribArray / gl.vertexAttrib4f on ANGLE D3D11 for uncolored
		// triangle batches like ArrowRenderer, matching HoldRenderer/NoteSplash which stay visible).
		fields.push({
			name: '_fmUnitCM',
			pos: Context.currentPos(),
			access: [APrivate],
			kind: FieldType.FVar(macro :Array<Float>, macro null)
		});
		fields.push({
			name: '_fmUnitCO',
			pos: Context.currentPos(),
			access: [APrivate],
			kind: FieldType.FVar(macro :Array<Float>, macro null)
		});

		// Patch render() to keep valid full-length colorMultiplier/colorOffset arrays on shared FlxShader
		// instances (prevents ANGLE D3D11 GL_INVALID_OPERATION / vertexAttrib4f glitches on Xbox UWP)
		// and patch addTriangles() to pre-cull before appending vertex attributes (fixes Flixel 5.6.1
		// quadratic numTriangles growth and culling alpha/color desync across all targets).
		for (f in fields) {
			if (f.name == 'render') {
				switch (f.kind) {
					case FFun(fun) if (fun.expr != null):
						final origExpr = fun.expr;
						fun.expr = macro {
							#if !flash
							if (indices != null && indices.length > 0 && graphics != null) {
								final _fmSh = this.shader != null ? this.shader : graphics.shader;
								if (_fmSh != null) {
									final _fmNeed = indices.length * 4;
									if (!(colored || hasColorOffsets)) {
										#if (flixel < "6.0.0")
										if (_fmUnitCM == null) _fmUnitCM = [];
										if (_fmUnitCO == null) _fmUnitCO = [];
										if (_fmUnitCM.length < _fmNeed) {
											var _fmU = _fmUnitCM.length;
											_fmUnitCM.resize(_fmNeed);
											while (_fmU < _fmNeed) {
												_fmUnitCM[_fmU++] = 1.0;
											}
										}
										if (_fmUnitCO.length < _fmNeed) {
											var _fmV = _fmUnitCO.length;
											_fmUnitCO.resize(_fmNeed);
											while (_fmV < _fmNeed) {
												_fmUnitCO[_fmV++] = 0.0;
											}
										}
										if (_fmSh.colorMultiplier != null) _fmSh.colorMultiplier.value = _fmUnitCM;
										if (_fmSh.colorOffset != null) _fmSh.colorOffset.value = _fmUnitCO;
										#else
										if (_fmSh.colorMultiplier != null) _fmSh.colorMultiplier.value = null;
										if (_fmSh.colorOffset != null) _fmSh.colorOffset.value = null;
										#end
									} else {
										if (colorMultipliers == null) colorMultipliers = [];
										if (colorOffsets == null) colorOffsets = [];
										if (colorMultipliers.length < _fmNeed) {
											var _fmM = colorMultipliers.length;
											colorMultipliers.resize(_fmNeed);
											while (_fmM < _fmNeed) {
												colorMultipliers[_fmM++] = 1.0;
											}
										}
										if (colorOffsets.length < _fmNeed) {
											var _fmO = colorOffsets.length;
											colorOffsets.resize(_fmNeed);
											while (_fmO < _fmNeed) {
												colorOffsets[_fmO++] = 0.0;
											}
										}
									}
									if (alphas != null && alphas.length < indices.length) {
										var _fmA = alphas.length;
										alphas.resize(indices.length);
										while (_fmA < indices.length) {
											alphas[_fmA++] = 1.0;
										}
									}
								}
							}
							#end
							$origExpr;
						};
					default:
				}
			} else if (f.name == 'addTriangles') {
				switch (f.kind) {
					case FFun(fun):
						fun.expr = macro {
							if (position == null)
								position = point.set();

							if (cameraBounds == null)
								cameraBounds = rect.set(0, 0, FlxG.width, FlxG.height);

							var verticesLength:Int = vertices.length;
							if (verticesLength == 0) {
								position.putWeak();
								cameraBounds.putWeak();
								return;
							}

							final posX = position.x;
							final posY = position.y;
							var minX:Float = posX + vertices[0];
							var maxX:Float = minX;
							var minY:Float = posY + vertices[1];
							var maxY:Float = minY;
							var bi:Int = 2;
							while (bi < verticesLength) {
								final vx = posX + vertices[bi];
								final vy = posY + vertices[bi + 1];
								if (vx < minX) minX = vx;
								else if (vx > maxX) maxX = vx;
								if (vy < minY) minY = vy;
								else if (vy > maxY) maxY = vy;
								bi += 2;
							}

							if (maxX < cameraBounds.x || minX > cameraBounds.x + cameraBounds.width
								|| maxY < cameraBounds.y || minY > cameraBounds.y + cameraBounds.height) {
								position.putWeak();
								cameraBounds.putWeak();
								return;
							}

							var prevVerticesLength:Int = this.vertices.length;
							var numberOfVertices:Int = Std.int(verticesLength / 2);
							var prevIndicesLength:Int = this.indices.length;
							var prevUVTDataLength:Int = this.uvtData.length;
							var prevNumberOfVertices:Int = this.numVertices;

							var i:Int = 0;
							var currentVertexPosition:Int = prevVerticesLength;
							while (i < verticesLength) {
								this.vertices[currentVertexPosition++] = posX + vertices[i];
								this.vertices[currentVertexPosition++] = posY + vertices[i + 1];
								i += 2;
							}

							var indicesLength:Int = indices.length;
							var uvtDataLength:Int = uvtData.length;
							for (ui in 0...uvtDataLength) {
								this.uvtData[prevUVTDataLength + ui] = uvtData[ui];
							}

							for (ii in 0...indicesLength) {
								this.indices[prevIndicesLength + ii] = indices[ii] + prevNumberOfVertices;
							}

							#if (flixel < "6.0.0")
							if (colored) {
								var prevColorsLength:Int = this.colors.length;
								var srcColorsLen:Int = colors != null ? colors.length : 0;
								for (ci in 0...numberOfVertices) {
									this.colors[prevColorsLength + ci] = ci < srcColorsLen ? colors[ci] : 0;
								}
								colorsPosition += numberOfVertices;
							}
							#end

							verticesPosition += verticesLength;
							indicesPosition += indicesLength;

							position.putWeak();
							cameraBounds.putWeak();

							#if !flash
							final am = transform != null ? transform.alphaMultiplier : 1.0;
							if (alphas == null)
								alphas = [];
							var aPos = alphas.length;
							alphas.resize(aPos + indicesLength);
							for (_ in 0...indicesLength) {
								alphas[aPos++] = am;
							}

							if (colored || hasColorOffsets) {
								if (colorMultipliers == null)
									colorMultipliers = [];
								if (colorOffsets == null)
									colorOffsets = [];

								final rm = transform != null ? transform.redMultiplier : 1.0;
								final gm = transform != null ? transform.greenMultiplier : 1.0;
								final bm = transform != null ? transform.blueMultiplier : 1.0;
								final ro = transform != null ? transform.redOffset : 0.0;
								final go = transform != null ? transform.greenOffset : 0.0;
								final bo = transform != null ? transform.blueOffset : 0.0;
								final ao = transform != null ? transform.alphaOffset : 0.0;

								var mPos = colorMultipliers.length;
								var oPos = colorOffsets.length;
								colorMultipliers.resize(mPos + indicesLength * 4);
								colorOffsets.resize(oPos + indicesLength * 4);
								for (_ in 0...indicesLength) {
									colorMultipliers[mPos++] = rm;
									colorMultipliers[mPos++] = gm;
									colorMultipliers[mPos++] = bm;
									colorMultipliers[mPos++] = 1.0;
									colorOffsets[oPos++] = ro;
									colorOffsets[oPos++] = go;
									colorOffsets[oPos++] = bo;
									colorOffsets[oPos++] = ao;
								}
							}
							#end
						};
					default:
				}
			}
		}

		var newField:Field = {
			name: 'addGradientTriangles',
			pos: Context.currentPos(),
			access: [APublic],
			kind: FieldType.FFun({
				args: [
					{
						name: 'vertices',
						type: macro :DrawData<Float>
					},
					{
						name: 'indices',
						type: macro :DrawData<Int>
					},
					{
						name: 'uvtData',
						type: macro :DrawData<Float>
					},
					{
						name: 'position',
						type: macro :FlxPoint,
						opt: true
					},
					{
						name: 'cameraBounds',
						type: macro :FlxRect,
						opt: true
					},
					{
						name: 'transforms',
						type: macro :haxe.ds.Vector<ColorTransform>,
						opt: true
					}
				],
				expr: macro {
					// hay glitches en el alpha de las holds
					// no es de aqui, ya llege a la conclusion de que no es dentro de aqui
					// otra cosa, el alpha que agarran es de los batchs anteriores (no estos)
					// tipo si yo pongo en el arrow renderer una alpha hardcodeadas, esa alpha se pone en las primeras holds
					if (position == null)
						position = point.set();

					if (cameraBounds == null)
						cameraBounds = rect.set(0, 0, FlxG.width, FlxG.height);

					var verticesLength:Int = vertices.length;
					if (verticesLength == 0) {
						position.putWeak();
						cameraBounds.putWeak();
						return;
					}

					// Pre-check bounds in local registers before writing to buffers (fixes culling bug & avoids splice())
					var minX:Float = position.x + vertices[0];
					var maxX:Float = minX;
					var minY:Float = position.y + vertices[1];
					var maxY:Float = minY;
					var bi:Int = 2;
					while (bi < verticesLength) {
						final vx = position.x + vertices[bi];
						final vy = position.y + vertices[bi + 1];
						if (vx < minX) minX = vx;
						else if (vx > maxX) maxX = vx;
						if (vy < minY) minY = vy;
						else if (vy > maxY) maxY = vy;
						bi += 2;
					}

					if (maxX < cameraBounds.x || minX > cameraBounds.x + cameraBounds.width
						|| maxY < cameraBounds.y || minY > cameraBounds.y + cameraBounds.height) {
						position.putWeak();
						cameraBounds.putWeak();
						return;
					}

					var prevVerticesLength:Int = this.vertices.length;
					var numberOfVertices:Int = Std.int(verticesLength / 2);
					var prevIndicesLength:Int = this.indices.length;
					var prevUVTDataLength:Int = this.uvtData.length;
					var prevNumberOfVertices:Int = this.numVertices;
					var prevColorsLength:Int = this.colors.length;

					var i:Int = 0;
					var currentVertexPosition:Int = prevVerticesLength;
					final posX = position.x;
					final posY = position.y;
					while (i < verticesLength) {
						this.vertices[currentVertexPosition++] = posX + vertices[i];
						this.vertices[currentVertexPosition++] = posY + vertices[i + 1];
						i += 2;
					}

					var indicesLength:Int = indices.length;
					var uvtDataLength:Int = uvtData.length;
					for (ui in 0...uvtDataLength) {
						this.uvtData[prevUVTDataLength + ui] = uvtData[ui];
					}

					for (ii in 0...indicesLength) {
						this.indices[prevIndicesLength + ii] = indices[ii] + prevNumberOfVertices;
					}

					if (colored) {
						for (ci in 0...numberOfVertices) {
							this.colors[prevColorsLength + ci] = 0;
						}
						colorsPosition += numberOfVertices;
					}

					verticesPosition += verticesLength;
					indicesPosition += indicesLength;

					position.putWeak();
					cameraBounds.putWeak();

					#if (flixel >= "5.2.0")
					final tLen = transforms.length;
					final needColors = colored || hasColorOffsets;
					if (needColors) {
						if (colorMultipliers == null)
							colorMultipliers = [];
						if (colorOffsets == null)
							colorOffsets = [];
					}

					var aPos = alphas.length;
					var mPos = needColors ? colorMultipliers.length : 0;
					var oPos = needColors ? colorOffsets.length : 0;
					alphas.resize(aPos + indicesLength);
					if (needColors) {
						colorMultipliers.resize(mPos + indicesLength * 4);
						colorOffsets.resize(oPos + indicesLength * 4);
					}

					if (tLen > 0 && indicesLength == tLen * 6) {
						for (s in 0...tLen) {
							final tr = transforms[s];
							final am = tr != null ? tr.alphaMultiplier : 1.0;
							if (needColors) {
								final rm = tr != null ? tr.redMultiplier : 1.0;
								final gm = tr != null ? tr.greenMultiplier : 1.0;
								final bm = tr != null ? tr.blueMultiplier : 1.0;
								final ro = tr != null ? tr.redOffset : 0.0;
								final go = tr != null ? tr.greenOffset : 0.0;
								final bo = tr != null ? tr.blueOffset : 0.0;
								final ao = tr != null ? tr.alphaOffset : 0.0;
								for (_ in 0...6) {
									alphas[aPos++] = am;
									colorMultipliers[mPos++] = rm;
									colorMultipliers[mPos++] = gm;
									colorMultipliers[mPos++] = bm;
									colorMultipliers[mPos++] = 1.0;
									colorOffsets[oPos++] = ro;
									colorOffsets[oPos++] = go;
									colorOffsets[oPos++] = bo;
									colorOffsets[oPos++] = ao;
								}
							} else {
								for (_ in 0...6) {
									alphas[aPos++] = am;
								}
							}
						}
					} else {
						for (_ in 0...indicesLength) {
							final tr = tLen > 0 ? transforms[Math.floor(_ / indicesLength * tLen)] : null;
							alphas[aPos++] = tr != null ? tr.alphaMultiplier : 1.0;
							if (needColors) {
								if (tr != null) {
									colorMultipliers[mPos++] = tr.redMultiplier;
									colorMultipliers[mPos++] = tr.greenMultiplier;
									colorMultipliers[mPos++] = tr.blueMultiplier;
									colorOffsets[oPos++] = tr.redOffset;
									colorOffsets[oPos++] = tr.greenOffset;
									colorOffsets[oPos++] = tr.blueOffset;
									colorOffsets[oPos++] = tr.alphaOffset;
								} else {
									colorMultipliers[mPos++] = 1.0;
									colorMultipliers[mPos++] = 1.0;
									colorMultipliers[mPos++] = 1.0;
									colorOffsets[oPos++] = 0.0;
									colorOffsets[oPos++] = 0.0;
									colorOffsets[oPos++] = 0.0;
									colorOffsets[oPos++] = 0.0;
								}
								colorMultipliers[mPos++] = 1.0;
							}
						}
					}
					#end
				}
			}),
		};

		fields.push(newField);

		return fields;
	}

	public static function buildFlxDrawQuadsItem():Array<Field> {
		var fields = Context.getBuildFields();

		// Clear stale colorMultiplier/colorOffset arrays on shared FlxShader instances
		// when rendering uncolored quad batches (fixes ANGLE D3D11 buffer bounds rejection).
		for (f in fields) {
			if (f.name == 'render') {
				switch (f.kind) {
					case FFun(fun) if (fun.expr != null):
						final origExpr = fun.expr;
						fun.expr = macro {
							#if !flash
							if (rects != null && rects.length > 0 && graphics != null) {
								final _fmSh = this.shader != null ? this.shader : graphics.shader;
								if (_fmSh != null && !(colored || hasColorOffsets)) {
									if (_fmSh.colorMultiplier != null) _fmSh.colorMultiplier.value = null;
									if (_fmSh.colorOffset != null) _fmSh.colorOffset.value = null;
								}
							}
							#end
							$origExpr;
						};
					default:
				}
			}
		}

		return fields;
	}
}
