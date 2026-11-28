#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SDK=${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}
ANDROID_JAR=${ANDROID_JAR:-$SDK/platforms/android-36/android.jar}
LIBXPOSED="$ROOT/libs/libxposed-api-102.jar"
if [[ ! -f "$ANDROID_JAR" ]]; then
    echo "Set ANDROID_JAR to the Android 36 platform android.jar" >&2
    exit 2
fi
OUT=$(mktemp -d /tmp/localainotif-contract-test.XXXXXX)
[[ "$OUT" == /tmp/localainotif-contract-test.* && "$(realpath "$OUT")" == "$OUT" ]]
trap 'rm -rf -- "$OUT"' EXIT

python3 - "$ROOT" "$OUT/sources.txt" <<'PY'
from pathlib import Path
import sys
root = Path(sys.argv[1])
out = Path(sys.argv[2])
sources = sorted(str(p) for p in (root / "src").rglob("*.java"))
sources.extend([
    str(root / "tests" / "InferenceProviderContractTest.java"),
    str(root / "tests" / "MiMoWorkerContractTest.java"),
])
out.write_text("\n".join(sources) + "\n", encoding="utf-8")
PY

javac --release 17 \
  -proc:none -encoding UTF-8 \
  -cp "$ANDROID_JAR:$LIBXPOSED" \
  -d "$OUT/classes" \
  @"$OUT/sources.txt"

java -Xverify:all -cp "$OUT/classes:$ANDROID_JAR:$LIBXPOSED" \
  io.github.internetbugs.localainotif.InferenceProviderContractTest
java -Xverify:all -cp "$OUT/classes:$ANDROID_JAR:$LIBXPOSED" \
  io.github.internetbugs.localainotif.MiMoWorkerContractTest
