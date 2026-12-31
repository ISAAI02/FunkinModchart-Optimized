package modchart.backend.standalone.adapters.psych;

#if (FM_ENGINE_VERSION == "1.0" || FM_ENGINE_VERSION == "0.7")
import backend.ClientPrefs;
import backend.Conductor;
import objects.Note;
import objects.NoteSplash;
import objects.StrumNote as Strum;
import states.PlayState;
#else
import ClientPrefs;
import Conductor;
import Note;
import PlayState;
import StrumNote as Strum;
#end
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import modchart.Manager;
import modchart.backend.standalone.FrameSnapshot;
import modchart.backend.standalone.IAdapter;
import modchart.backend.standalone.IFastAdapter;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Psych implements IFastAdapter {
	private var __fCrochet:Float = 0;
	private var __cachedItems:Array<Array<Array<FlxSprite>>> = [[[], [], [], []], [[], [], [], []]];
	private var __cachedStrums:Array<Array<Strum>> = [[null, null, null, null], [null, null, null, null]];
	private var __cachedRecX:Array<Array<Float>> = [[0, 0, 0, 0], [0, 0, 0, 0]];
	private var __cachedRecY:Array<Array<Float>> = [[0, 0, 0, 0], [0, 0, 0, 0]];
	private var __cachedDownscroll:Bool = false;
	private var __frameCached:Bool = false;
	private var __cachedCamera:Array<FlxCamera> = [null];

	public function new() {
		try {
			setupLuaFunctions();
		} catch (e) {
			trace('[FunkinModchart Psych Adapter] Failed while adding lua functions: $e');
		}
	}

	public function onModchartingDispose() {}

	public function onModchartingInitialization() {
		__fCrochet = (Conductor.crochet + 8) / 4;
	}

	private function setupLuaFunctions() {
		#if LUA_ALLOWED
		// todo
		#end
	}

	public function isTapNote(sprite:FlxSprite) {
		return sprite is Note;
	}

	// Song related
	public function getSongPosition():Float {
		return Conductor.songPosition;
	}

	public function getCurrentBeat():Float {
		@:privateAccess
		return PlayState.instance.curDecBeat;
	}

	public function getCurrentCrochet():Float {
		return Conductor.crochet;
	}

	public function getBeatFromStep(step:Float)
		return step * .25;

	public function arrowHit(arrow:FlxSprite) {
		if (arrow is Note)
			return cast(arrow, Note).wasGoodHit;
		return false;
	}

	public function isHoldEnd(arrow:FlxSprite) {
		if (arrow is Note) {
			final castedNote = cast(arrow, Note);

			if (castedNote.nextNote != null)
				return !castedNote.nextNote.isSustainNote;
		}
		return false;
	}

	public function getLaneFromArrow(arrow:FlxSprite) {
		if (arrow is Note)
			return cast(arrow, Note).noteData;
		else if (arrow is Strum) @:privateAccess
			return cast(arrow, Strum).noteData;
		#if (FM_ENGINE_VERSION >= "1.0")
		if (arrow is NoteSplash) @:privateAccess
			return cast(arrow, NoteSplash).babyArrow.noteData;
		#end

		return 0;
	}

	public function getPlayerFromArrow(arrow:FlxSprite) {
		if (arrow is Note)
			return cast(arrow, Note).mustPress ? 1 : 0;
		if (arrow is Strum) @:privateAccess
			return cast(arrow, Strum).player;
		#if (FM_ENGINE_VERSION >= "1.0")
		if (arrow is NoteSplash) @:privateAccess
			return cast(arrow, NoteSplash).babyArrow.player;
		#end
		return 0;
	}

	public function getKeyCount(?player:Int = 0):Int {
		return 4;
	}

	public function getPlayerCount():Int {
		return 2;
	}

	public function getTimeFromArrow(arrow:FlxSprite) {
		if (arrow is Note)
			return cast(arrow, Note).strumTime;

		return 0;
	}

	public function getHoldSubdivisions(hold:FlxSprite):Int {
		if (hold == null || hold.frame == null || hold.frame.frame == null)
			return 1;
		final pxLen = hold.frame.frame.height * Math.abs(hold.scale.y);
		if (isHoldEnd(hold))
			return pxLen <= 40 ? 1 : 2;
		if (pxLen <= 40)
			return 1;
		if (pxLen <= 75)
			return 2;
		if (pxLen <= 120)
			return 3;
		return 4;
	}

	public function getHoldLength(item:FlxSprite):Float
		return __fCrochet;

	public function getHoldParentTime(arrow:FlxSprite) {
		final note:Note = cast arrow;
		return note.parent != null ? note.parent.strumTime : note.strumTime;
	}

	public function getDownscroll():Bool {
		#if (FM_ENGINE_VERSION >= "0.7")
		return ClientPrefs.data.downScroll;
		#else
		return ClientPrefs.downScroll;
		#end
	}

	inline function getStrumFromInfo(lane:Int, player:Int):Strum {
		var found:Strum = (__cachedStrums[player] != null) ? __cachedStrums[player][lane] : null;
		if (found == null || !found.alive) {
			final group = player == 0 ? PlayState.instance.opponentStrums : PlayState.instance.playerStrums;
			final members = group.members;
			found = null;
			for (i in 0...members.length) {
				final str = members[i];
				@:privateAccess
				if (str != null && str.noteData == lane) {
					if (__cachedStrums[player] == null)
						__cachedStrums[player] = [];
					__cachedStrums[player][lane] = str;
					found = str;
					break;
				}
			}
		}
		return found;
	}

	public function getDefaultReceptorX(lane:Int, player:Int):Float {
		if (__frameCached && player >= 0 && player < __cachedRecX.length && lane >= 0 && lane < 4)
			return __cachedRecX[player][lane];
		final strum = getStrumFromInfo(lane, player);
		return strum != null ? strum.x : 0;
	}

	public function getDefaultReceptorY(lane:Int, player:Int):Float {
		if (__frameCached && player >= 0 && player < __cachedRecY.length && lane >= 0 && lane < 4)
			return __cachedRecY[player][lane];
		final strum = getStrumFromInfo(lane, player);
		if (strum == null)
			return 0;
		return getDownscroll() ? FlxG.height - strum.y - Note.swagWidth : strum.y;
	}

	public function getArrowCamera():Array<FlxCamera> {
		__cachedCamera[0] = PlayState.instance.camHUD;
		return __cachedCamera;
	}

	public function getCurrentScrollSpeed():Float {
		return PlayState.instance.songSpeed * .45;
	}

	// Fast-path: populates a flat FrameSnapshot directly from PlayState (zero per-arrow virtual calls)
	public function fillFrame(snapshot:FrameSnapshot):Void {
		snapshot.reset();
		final ps = PlayState.instance;
		final flxH = FlxG.height;
		final swagW = Note.swagWidth;
		final downScroll = getDownscroll();
		__cachedDownscroll = downScroll;
		__frameCached = true;

		snapshot.songPosition = Conductor.songPosition;
		@:privateAccess snapshot.curBeat = ps.curDecBeat;
		snapshot.crochet = Conductor.crochet;
		snapshot.scrollSpeed = ps.songSpeed * 0.45;
		snapshot.keyCount = 4;
		snapshot.playerCount = 2;
		snapshot.downscroll = downScroll;

		for (p in 0...__cachedStrums.length) {
			final row = __cachedStrums[p];
			if (row != null) {
				for (l in 0...row.length) {
					row[l] = null;
					__cachedRecX[p][l] = 0;
					__cachedRecY[p][l] = 0;
				}
			}
		}

		final strumMembers = ps.strumLineNotes.members;
		for (i in 0...strumMembers.length) {
			final strumNote = strumMembers[i];
			if (strumNote == null || !strumNote.alive)
				continue;
			@:privateAccess {
				final p = strumNote.player;
				final lane = strumNote.noteData;
				snapshot.ensurePlayer(p);
				if (__cachedStrums[p] == null) {
					__cachedStrums[p] = [];
					__cachedRecX[p] = [];
					__cachedRecY[p] = [];
				}
				final rx = strumNote.x;
				final ry = downScroll ? (flxH - strumNote.y - swagW) : strumNote.y;
				__cachedStrums[p][lane] = strumNote;
				__cachedRecX[p][lane] = rx;
				__cachedRecY[p][lane] = ry;
				snapshot.setReceptorDefault(p, lane, rx, ry);
				snapshot.receptors[p].push(strumNote);
				snapshot.receptorLane[p].push(lane);
				snapshot.receptorTime[p].push(0);
			}
		}

		final holdLen = __fCrochet;
		final noteMembers = ps.notes.members;
		for (i in 0...noteMembers.length) {
			final note = noteMembers[i];
			if (note == null || !note.alive || note.alpha <= 0)
				continue;
			final p = note.mustPress ? 1 : 0;
			snapshot.ensurePlayer(p);
			if (note.isSustainNote) {
				final isEnd = note.nextNote != null && !note.nextNote.isSustainNote;
				var subdivs = 1;
				if (note.frame != null && note.frame.frame != null) {
					final pxLen = note.frame.frame.height * Math.abs(note.scale.y);
					if (isEnd)
						subdivs = pxLen <= 40 ? 1 : 2;
					else if (pxLen <= 40)
						subdivs = 1;
					else if (pxLen <= 75)
						subdivs = 2;
					else if (pxLen <= 120)
						subdivs = 3;
					else
						subdivs = 4;
				}
				snapshot.holds[p].push(note);
				snapshot.holdLane[p].push(note.noteData);
				snapshot.holdTime[p].push(note.strumTime);
				snapshot.holdParentTime[p].push(note.parent != null ? note.parent.strumTime : note.strumTime);
				snapshot.holdLen[p].push(holdLen);
				snapshot.holdIsEnd[p].push(isEnd);
				snapshot.holdHit[p].push(note.wasGoodHit);
				snapshot.holdSubdivs[p].push(subdivs);
			} else {
				snapshot.arrows[p].push(note);
				snapshot.arrowLane[p].push(note.noteData);
				snapshot.arrowTime[p].push(note.strumTime);
			}
		}

		#if (FM_ENGINE_VERSION >= "1.0")
		final splashMembers = ps.grpNoteSplashes.members;
		for (i in 0...splashMembers.length) {
			final splash = splashMembers[i];
			if (splash == null || !splash.alive || !splash.active || splash.alpha <= 0)
				continue;
			@:privateAccess {
				final baby = splash.babyArrow;
				if (baby != null) {
					final p = baby.player;
					snapshot.ensurePlayer(p);
					snapshot.attachments[p].push(splash);
					snapshot.attachLane[p].push(baby.noteData);
					snapshot.attachTime[p].push(0);
				}
			}
		}
		#end
	}

	// 0 receptors
	// 1 tap arrows
	// 2 hold arrows
	// 3 splashes
	public function getArrowItems() {
		final pspr = __cachedItems;
		for (p in 0...pspr.length) {
			final buckets = pspr[p];
			if (buckets != null) {
				for (b in 0...buckets.length)
					buckets[b].resize(0);
			}
		}

		// Clear cached strums & precompute frame values in one pass
		__cachedDownscroll = getDownscroll();
		__frameCached = true;
		for (p in 0...__cachedStrums.length) {
			final row = __cachedStrums[p];
			if (row != null) {
				for (l in 0...row.length) {
					row[l] = null;
					__cachedRecX[p][l] = 0;
					__cachedRecY[p][l] = 0;
				}
			}
		}

		final strumMembers = PlayState.instance.strumLineNotes.members;
		final flxH = FlxG.height;
		final swagW = Note.swagWidth;
		for (i in 0...strumMembers.length) {
			final strumNote = strumMembers[i];
			if (strumNote == null || !strumNote.alive)
				continue;
			@:privateAccess {
				final p = strumNote.player;
				final lane = strumNote.noteData;
				if (pspr[p] == null)
					pspr[p] = [[], [], [], []];
				pspr[p][0].push(strumNote);

				if (__cachedStrums[p] == null) {
					__cachedStrums[p] = [];
					__cachedRecX[p] = [];
					__cachedRecY[p] = [];
				}
				__cachedStrums[p][lane] = strumNote;
				__cachedRecX[p][lane] = strumNote.x;
				__cachedRecY[p][lane] = __cachedDownscroll ? (flxH - strumNote.y - swagW) : strumNote.y;
			}
		}

		final noteMembers = PlayState.instance.notes.members;
		for (i in 0...noteMembers.length) {
			final note = noteMembers[i];
			if (note == null || !note.alive || note.alpha <= 0)
				continue;
			final p = note.mustPress ? 1 : 0;
			if (pspr[p] == null)
				pspr[p] = [[], [], [], []];
			pspr[p][note.isSustainNote ? 2 : 1].push(note);
		}

		#if (FM_ENGINE_VERSION >= "1.0")
		final splashMembers = PlayState.instance.grpNoteSplashes.members;
		for (i in 0...splashMembers.length) {
			final splash = splashMembers[i];
			if (splash == null || !splash.alive || !splash.active || splash.alpha <= 0)
				continue;
			@:privateAccess {
				if (splash.babyArrow != null) {
					final p = splash.babyArrow.player;
					if (pspr[p] == null)
						pspr[p] = [[], [], [], []];
					pspr[p][3].push(splash);
				}
			}
		}
		#end

		return pspr;
	}
}
