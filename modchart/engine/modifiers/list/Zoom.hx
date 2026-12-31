package modchart.engine.modifiers.list;

import flixel.FlxG;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Zoom extends Modifier {
	var zoomID:Int;
	var miniID:Int;
	var localZoomID:Int;
	var localMiniID:Int;

	var __curPercent:Null<Float> = -1;
	var __localPercent:Null<Float> = -1;

	public function new(pf) {
		super(pf);

		zoomID = findID('zoom');
		miniID = findID('mini');
		localZoomID = findID('localZoom');
		localMiniID = findID('localMini');
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		updatePercent(params);

		if (__curPercent != 1) {
			final ox = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameHalfW : (FlxG.width * .5);
			final oy = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameHalfH : (FlxG.height * .5);
			final amt = __curPercent;
			curPos.x = (curPos.x - ox) * amt + ox;
			curPos.y = (curPos.y - oy) * amt + oy;
			curPos.z = curPos.z * amt;
		}
		if (__localPercent != 1) {
			final kCount = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameKeyCount : getKeyCount(params.player);
			final ox = getReceptorX(Math.round(kCount * .5), params.player);
			final oy = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameHalfH : (FlxG.height * .5);
			final amt = __localPercent;
			curPos.x = (curPos.x - ox) * amt + ox;
			curPos.y = (curPos.y - oy) * amt + oy;
			curPos.z = curPos.z * amt;
		}
		return curPos;
	}

	override public function visuals(data:VisualParameters, params:ModifierParameters):VisualParameters {
		if (__curPercent == null)
			updatePercent(params);

		final mult = __curPercent * __localPercent;
		if (mult != 1) {
			data.scaleX *= mult;
			data.scaleY *= mult;
		}

		__curPercent = __localPercent = null;

		return data;
	}

	inline function updatePercent(params:ModifierParameters) {
		final player = params.player;
		__curPercent = 1 + ((-getUnsafe(zoomID, player) + getUnsafe(miniID, player)) * 0.5);
		__localPercent = 1 + ((-getUnsafe(localZoomID, player) + getUnsafe(localMiniID, player)) * 0.5);
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(zoomID, player) != 0 || getUnsafe(miniID, player) != 0 || getUnsafe(localZoomID, player) != 0 || getUnsafe(localMiniID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
