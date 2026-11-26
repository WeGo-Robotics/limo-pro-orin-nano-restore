#!/bin/bash
# NVIDIA 복원 스크립트(nvrestore_partitions.sh)의 보드 검사를 완화합니다.
#
# 원본 스크립트는 이미지를 백업한 모듈과 복원할 모듈의 리비전(H.1, L.1 등)까지 같아야 복원합니다.
# WeGo 이미지는 모듈 리비전이 다른 제어기(기본: H.1, 블록 코딩: L.1)에서 백업했으므로,
# 보드 번호(3767)와 SKU(0003)만 같으면 복원되도록 비교 조건 한 줄을 바꿉니다.
#
# 사용법: sudo ./patch_board_check.sh <Linux_for_Tegra 경로>
#   예)   sudo ./patch_board_check.sh ~/jetson/Linux_for_Tegra
# 원본은 nvrestore_partitions.sh.orig 로 보관합니다. 여러 번 실행해도 안전합니다.
set -euo pipefail

L4T=${1:-}
[ -n "$L4T" ] || { echo "사용법: sudo $0 <Linux_for_Tegra 경로>"; exit 1; }
F="$L4T/tools/backup_restore/nvrestore_partitions.sh"
[ -f "$F" ] || { echo "파일이 없습니다: $F"; exit 1; }
[ -w "$F" ] || { echo "쓰기 권한이 없습니다. sudo로 실행하세요."; exit 1; }

ORIG='if [[ "${FIELDS[2]}" == "${BOARD_SPEC}" ]]; then'
NEW='if [[ "$(echo "${FIELDS[2]}" | cut -d- -f1,3)" == "$(echo "${BOARD_SPEC}" | cut -d- -f1,3)" ]]; then'

if grep -qF "$NEW" "$F"; then
    echo "[완료] 이미 적용되어 있습니다: $F"
    exit 0
fi
if [ "$(grep -cF "$ORIG" "$F")" != 1 ]; then
    echo "[중단] 바꿀 줄을 찾지 못했습니다. R36.4.4 BSP의 원본 파일인지 확인하세요: $F"
    exit 1
fi

[ -e "$F.orig" ] || cp -p "$F" "$F.orig"
python3 - "$F" "$ORIG" "$NEW" <<'EOF'
import sys
path, orig, new = sys.argv[1:4]
s = open(path).read()
open(path, "w").write(s.replace(orig, new, 1))
EOF

grep -qF "$NEW" "$F" && echo "[완료] 보드 검사 완화 적용: $F (원본: $F.orig)"
