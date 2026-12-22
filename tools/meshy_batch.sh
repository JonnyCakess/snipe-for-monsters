#!/usr/bin/env bash
# Snipe for Monsters :: generate the 18 hero monster meshes (or another list) with the Meshy CLI (0.4.0).
#
#   tools/meshy_batch.sh --dry-run            plan + free cost estimates (meshy make --dry-run), spends nothing
#   tools/meshy_batch.sh                      generate all heroes (asks once before spending credits)
#   tools/meshy_batch.sh --only 8,16 --yes    just these species ids, no question
#   tools/meshy_batch.sh --list tools/meshy_guns.tsv     another list: meshy_guns.tsv, meshy_dummies.tsv, meshy_eggs.tsv
#                                                        (default meshy_heroes.tsv; works with every option)
#   options: --polycount N (override every target), --texres 1k|2k|4k (default 2k), --out DIR
#
# A list may set its own shared style in header lines: "# label:", "# style:", "# negative:", "# avoid:".
#
# Per item (prompts: the .tsv lists, docs: research/MESHY_HEROES.md and MESHY_GEAR.md):
#   text-to-3d preview -> project init -> wait -> refine (PBR, textures) -> wait -> remesh (triangles, target
#   polycount, glb + fbx) -> wait -> download GLB + FBX + the preview thumbnail into ./meshy_output/<Name>.glb
# Resumable: every task id is saved in meshy_output/state/<Name>.env, a re-run continues where it stopped
# (never pays twice for a finished stage; a timed-out wait just waits again). Exit 9 (no credits) stops the batch.
#
# Needs: Node.js 22.12+ with npm, network, a Meshy login (`npm exec --yes --package=meshy-cli@0.4.0 -- meshy auth
# login`), and credits. Run it from the repo root (or anywhere: paths are relative to the current directory).
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TSV="$HERE/meshy_heroes.tsv"
OUT="./meshy_output"
DRY=0
YES=0
ONLY=""
POLY=""
TEXRES="2k"
while [ $# -gt 0 ]; do
	case "$1" in
		--dry-run) DRY=1 ;;
		--yes|-y) YES=1 ;;
		--only) ONLY="$2"; shift ;;
		--list) TSV="${2:-}"; shift ;;
		--polycount) POLY="$2"; shift ;;
		--texres) TEXRES="$2"; shift ;;
		--out) OUT="$2"; shift ;;
		-h|--help) sed -n '2,21p' "$0"; exit 0 ;;
		*) echo "unknown option $1" >&2; exit 2 ;;
	esac
	shift
done

# shared style (keeps the 18 one family) + negative prompt; Meshy prompts are limited to 600 characters
STYLE="cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset"
NEGATIVE="realistic, photorealistic, scary, horror, gore, blood, thin spindly limbs, tiny noisy details, fur strands, text, logo, letters, watermark, base, pedestal, platform, ground plane, background scene, multiple characters, cropped, cut off, lying down, sitting, T-pose, weapons, rider, human"
AVOID_SHORT="Avoid: realistic, scary, thin limbs, text, base, background."
LABEL="hero"
COMMON=(--output-schema v1 --format json --no-update-check)

log() { printf '%s\n' "$*" >&2; }
die() { log "ERROR: $*"; exit 1; }

# ---------------------------------------------------------------- runner
command -v node >/dev/null 2>&1 || die "Node.js 22.12+ is required (https://nodejs.org)"
NODE_V="$(node -p 'process.versions.node')"
node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(a>22||(a===22&&b>=12)?0:1)' \
	|| die "Node.js $NODE_V is too old: install 22.12 or newer"
if command -v meshy >/dev/null 2>&1 && [ "$(meshy --version 2>/dev/null | tr -d '[:space:]')" = "0.4.0" ]; then
	MESHY=(meshy)
else
	command -v npm >/dev/null 2>&1 || die "npm is missing (it ships with Node.js)"
	MESHY=(npm exec --yes --package=meshy-cli@0.4.0 -- meshy)
fi

# JSON field from stdin: jget result.submission.task_id
jget() {
	node -e '
let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{
  let o; try { o = JSON.parse(s.slice(s.indexOf("{"))); } catch (e) { process.exit(0); }
  const v = process.argv[1].split(".").reduce((a,k)=>a==null?a:a[k], o);
  if (v != null) console.log(typeof v === "object" ? JSON.stringify(v) : String(v));
});' "$1"
}

# run a meshy command, keep stdout (JSON) in $LAST, return its exit code
LAST=""
run() {
	LAST="$("${MESHY[@]}" "$@")"
	local rc=$?
	if [ $rc -eq 9 ]; then
		log "Meshy says: not enough credits (exit 9). Stopping; finished models are kept. Top up at https://www.meshy.ai and re-run."
		exit 9
	fi
	return $rc
}

# ---------------------------------------------------------------- items
[ -f "$TSV" ] || [ ! -f "$HERE/$TSV" ] || TSV="$HERE/$TSV"
[ -f "$TSV" ] || die "no such list: $TSV"
header() { sed -n "s/^# $1: *//p" "$TSV" | tr -d '\r' | head -n 1; }
v="$(header label)"; [ -z "$v" ] || LABEL="$v"
v="$(header style)"; [ -z "$v" ] || STYLE="$v"
v="$(header negative)"; [ -z "$v" ] || NEGATIVE="$v"
v="$(header avoid)"; [ -z "$v" ] || AVOID_SHORT="$v"
KIND="$LABEL"; COL4="type"; [ "$LABEL" != hero ] || { KIND="species"; COL4="gait"; }
PLURAL="${LABEL}s"
case "$LABEL" in hero) PLURAL="heroes" ;; dummy) PLURAL="dummies" ;; esac
IDS=(); NAMES=(); GAITS=(); TRIS=(); PROMPTS=()
while IFS=$'\t' read -r id name biome gait tris desc; do
	case "$id" in ''|'#'*) continue ;; esac
	if [ -n "$ONLY" ] && ! printf ',%s,' "$ONLY" | grep -q ",$id,"; then continue; fi
	IDS+=("$id"); NAMES+=("$name"); GAITS+=("$gait"); TRIS+=("${POLY:-$tris}"); PROMPTS+=("$desc, $STYLE")
done < <(tr -d '\r' < "$TSV"; echo)
[ ${#IDS[@]} -gt 0 ] || die "no $PLURAL selected (check --only)"

HELP="$("${MESHY[@]}" text-to-3d create --help 2>&1 || true)"
HAS_NEG=0
printf '%s' "$HELP" | grep -q -- '--negative-prompt' && HAS_NEG=1

prompt_for() { # $1 = index -> final prompt (<= 600 chars)
	local p="${PROMPTS[$1]}"
	if [ $HAS_NEG -eq 0 ] && [ $(( ${#p} + 1 + ${#AVOID_SHORT} )) -le 600 ]; then
		p="$p $AVOID_SHORT"
	fi
	printf '%s' "${p:0:600}"
}

file_for() { printf '%s' "${NAMES[$1]// /_}"; }

# ---------------------------------------------------------------- dry run
if [ $DRY -eq 1 ]; then
	log "PLAN (${#IDS[@]} $PLURAL) -> $OUT/<Name>.glb (+ .fbx, preview png)"
	log "  per $LABEL: text-to-3d preview -> refine (--enable-pbr true --texture-resolution $TEXRES) -> remesh (--topology triangle --target-polycount N --target-formats glb,fbx) -> download"
	[ $HAS_NEG -eq 1 ] && log "  negative prompt: --negative-prompt" || log "  negative prompt: CLI has no --negative-prompt flag here, appending: $AVOID_SHORT"
	TOTAL=0
	for i in "${!IDS[@]}"; do
		p="$(prompt_for "$i")"
		log ""
		log "[$((i + 1))/${#IDS[@]}] $KIND ${IDS[$i]} ${NAMES[$i]}  $COL4 ${GAITS[$i]}  ${TRIS[$i]} tris  -> $OUT/$(file_for "$i").glb"
		log "  prompt (${#p} chars): $p"
		if run make "$p" --dry-run "${COMMON[@]}"; then
			c="$(printf '%s' "$LAST" | jget result.estimated_credits)"
			steps="$(printf '%s' "$LAST" | jget result.steps)"
			log "  meshy make --dry-run: ${c:-unknown} credits for ${steps:-?}"
			case "$c" in ''|*[!0-9.]*) ;; *) TOTAL="$(node -p "$TOTAL + $c")" ;; esac
		else
			log "  (meshy make --dry-run failed: exit $?; no estimate)"
		fi
	done
	log ""
	log "ESTIMATE: about $TOTAL credits for preview + refine (CLI planner). The remesh step is extra: see"
	log "https://docs.meshy.ai/en/api/pricing for its current price. Nothing was submitted."
	if run balance "${COMMON[@]}"; then
		log "Balance: $(printf '%s' "$LAST" | jget result)"
	fi
	exit 0
fi

# ---------------------------------------------------------------- preflight
run auth status --format json --no-update-check
if [ "$(printf '%s' "$LAST" | jget verified)" != "true" ]; then
	die "not logged in to Meshy. Run: ${MESHY[*]} auth login   (then run this script again)"
fi
if run balance "${COMMON[@]}"; then
	log "Meshy balance: $(printf '%s' "$LAST" | jget result)"
fi
if [ $YES -eq 0 ]; then
	log "About to generate ${#IDS[@]} $LABEL meshes (preview + refine + remesh each = paid). Estimate first with --dry-run."
	read -r -p "Continue? [y/N] " ans
	case "$ans" in y|Y|yes|YES) ;; *) log "cancelled"; exit 0 ;; esac
fi
mkdir -p "$OUT/state" || die "cannot create $OUT"
WS="$OUT"
ROOT="$OUT"

# wait for a task (exit 8 = timeout: the task keeps running; wait again)
wait_task() { # resource id project stage
	local tries=0
	while :; do
		run "$1" wait "$2" --timeout 600 --project "$3" --stage "$4" --workspace "$WS" "${COMMON[@]}"
		local rc=$?
		[ $rc -eq 0 ] && return 0
		if [ $rc -eq 8 ] && [ $tries -lt 6 ]; then
			tries=$((tries + 1))
			log "  still running ($4 $2), waiting again..."
			continue
		fi
		log "  $4 task $2 failed (exit $rc): $(printf '%s' "$LAST" | jget error.message)"
		return $rc
	done
}

FAILED=()
for i in "${!IDS[@]}"; do
	NAME="$(file_for "$i")"
	STATE="$OUT/state/$NAME.env"
	PREVIEW_ID=""; PROJECT_DIR=""; REFINE_ID=""; REMESH_ID=""; DONE=""
	# shellcheck disable=SC1090
	[ -f "$STATE" ] && . "$STATE"
	save() {
		printf 'PREVIEW_ID=%q\nPROJECT_DIR=%q\nREFINE_ID=%q\nREMESH_ID=%q\nDONE=%q\n' \
			"$PREVIEW_ID" "$PROJECT_DIR" "$REFINE_ID" "$REMESH_ID" "$DONE" > "$STATE"
	}
	log ""
	log "== [$((i + 1))/${#IDS[@]}] ${IDS[$i]} ${NAMES[$i]} -> $OUT/$NAME.glb"
	if [ "$DONE" = "1" ] && [ -f "$OUT/$NAME.glb" ]; then
		log "  already done"
		continue
	fi

	# 1. preview (geometry)
	if [ -z "$PREVIEW_ID" ]; then
		P="$(prompt_for "$i")"
		ARGS=(text-to-3d create --mode preview --prompt "$P" --target-formats glb --async)
		[ $HAS_NEG -eq 1 ] && ARGS+=(--negative-prompt "$NEGATIVE")
		run "${ARGS[@]}" "${COMMON[@]}" || { log "  preview submit failed: $(printf '%s' "$LAST" | jget error.message)"; FAILED+=("$NAME"); continue; }
		PREVIEW_ID="$(printf '%s' "$LAST" | jget result.submission.task_id)"
		[ -n "$PREVIEW_ID" ] || { log "  no task id in the answer"; FAILED+=("$NAME"); continue; }
		save
		log "  preview task $PREVIEW_ID"
	fi
	if [ -z "$PROJECT_DIR" ]; then
		run project init --root "$ROOT" --name "$NAME" --task-id "$PREVIEW_ID" --task-type text-to-3d --workspace "$WS" "${COMMON[@]}" \
			|| { log "  project init failed"; FAILED+=("$NAME"); continue; }
		PROJECT_DIR="$(printf '%s' "$LAST" | jget result.project_dir)"
		save
	fi
	if [ -z "$REFINE_ID" ]; then
		log "  waiting for the preview (a few minutes)..."
		wait_task text-to-3d "$PREVIEW_ID" "$PROJECT_DIR" preview || { FAILED+=("$NAME"); continue; }
		# free rendered preview of the geometry, for review
		run download --task-json "$PROJECT_DIR/task_$PREVIEW_ID.json" --asset thumbnail.primary --output "$PROJECT_DIR/preview.png" \
			--project "$PROJECT_DIR" --stage preview --workspace "$WS" "${COMMON[@]}" >/dev/null 2>&1 || true

		# 2. refine (textures)
		run text-to-3d create --mode refine --preview-task-id "$PREVIEW_ID" --enable-pbr true --texture-resolution "$TEXRES" \
			--target-formats glb --async --project "$PROJECT_DIR" --stage refine --workspace "$WS" "${COMMON[@]}" \
			|| { log "  refine submit failed: $(printf '%s' "$LAST" | jget error.message)"; FAILED+=("$NAME"); continue; }
		REFINE_ID="$(printf '%s' "$LAST" | jget result.submission.task_id)"
		save
		log "  refine task $REFINE_ID"
	fi
	if [ -z "$REMESH_ID" ]; then
		log "  waiting for the textures..."
		wait_task text-to-3d "$REFINE_ID" "$PROJECT_DIR" refine || { FAILED+=("$NAME"); continue; }

		# 3. remesh to the game budget (keeps the texture), GLB + FBX
		run remesh create --input-task-id "$REFINE_ID" --topology triangle --target-polycount "${TRIS[$i]}" --target-formats glb,fbx \
			--async --project "$PROJECT_DIR" --stage remesh --workspace "$WS" "${COMMON[@]}" \
			|| { log "  remesh submit failed: $(printf '%s' "$LAST" | jget error.message)"; FAILED+=("$NAME"); continue; }
		REMESH_ID="$(printf '%s' "$LAST" | jget result.submission.task_id)"
		save
		log "  remesh task $REMESH_ID (${TRIS[$i]} triangles)"
	fi
	log "  waiting for the remesh..."
	wait_task remesh "$REMESH_ID" "$PROJECT_DIR" remesh || { FAILED+=("$NAME"); continue; }

	# 4. download
	for fmt in glb fbx; do
		if [ ! -f "$OUT/$NAME.$fmt" ]; then
			run download --task-json "$PROJECT_DIR/task_$REMESH_ID.json" --model-format "$fmt" --output "$OUT/$NAME.$fmt" \
				--project "$PROJECT_DIR" --stage delivered --workspace "$WS" "${COMMON[@]}" \
				|| log "  $fmt download failed: $(printf '%s' "$LAST" | jget error.message)"
		fi
	done
	[ -f "$PROJECT_DIR/preview.png" ] && cp -n "$PROJECT_DIR/preview.png" "$OUT/$NAME.preview.png" 2>/dev/null
	if [ -f "$OUT/$NAME.glb" ]; then
		DONE=1
		save
		C="$(printf '%s' "$LAST" | jget result.task.consumed_credits)"
		log "  done: $OUT/$NAME.glb${C:+ (last stage used $C credits)}"
	else
		FAILED+=("$NAME")
	fi
done

log ""
if [ ${#FAILED[@]} -gt 0 ]; then
	log "Unfinished: ${FAILED[*]} - run the script again to continue them (finished stages are not paid again)."
	exit 1
fi
log "All done. Look at $OUT/*.preview.png, then import the .glb files into Studio (README: 3D meshes)."
