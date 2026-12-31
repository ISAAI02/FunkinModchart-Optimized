package modchart.engine.modifiers.list;

import flixel.FlxG;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Rotate extends Modifier {
	var _rotXID:Int;
	var _rotYID:Int;
	var _rotZID:Int;
	var _originVec:Vector3 = new Vector3();

	public function new(pf) {
		super(pf);

		final rn = getRotateName();
		_rotXID = findID(rn + 'X');
		_rotYID = findID(rn + 'Y');
		_rotZID = findID(rn + 'Z');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;

		final angleX = getUnsafe(_rotXID, player);
		final angleY = getUnsafe(_rotYID, player);
		final angleZ = getUnsafe(_rotZID, player);

		if (angleX == 0 && angleY == 0 && angleZ == 0)
			return curPos;

		writeOrigin(curPos, params, _originVec);
		curPos.x -= _originVec.x;
		curPos.y -= _originVec.y;
		curPos.z -= _originVec.z;
		ModchartUtil.rotate3DVectorInto(curPos, angleX, angleY, angleZ, curPos);
		curPos.x += _originVec.x;
		curPos.y += _originVec.y;
		curPos.z += _originVec.z;
		return curPos;
	}

	public function writeOrigin(curPos:Vector3, params:ModifierParameters, out:Vector3):Vector3 {
		final kCount = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameKeyCount : getKeyCount(params.player);
		final fixedLane = Math.round(kCount * .5);
		final halfH = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameHalfH : (FlxG.height * 0.5);
		out.setTo(getReceptorX(fixedLane, params.player), halfH, 0);
		return out;
	}

	public function getOrigin(curPos:Vector3, params:ModifierParameters):Vector3 {
		return writeOrigin(curPos, params, new Vector3());
	}

	public function getRotateName():String
		return 'rotate';

	override public function isEnabled(player:Int):Bool
		return getUnsafe(_rotXID, player) != 0 || getUnsafe(_rotYID, player) != 0 || getUnsafe(_rotZID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
