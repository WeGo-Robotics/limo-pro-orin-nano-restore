# WeGo LIMO Pro — Orin Nano 이미지 복원

LIMO Pro의 Jetson Orin Nano 제어기를 WeGo 이미지로 되돌리는 방법입니다.
NVIDIA 공식 백업·복원 도구(`l4t_backup_restore.sh`)를 사용해 NVMe와 QSPI 부트로더를 한 번에 복원합니다.

이미지는 **기본 버전**과 **블록 코딩 버전** 두 가지가 있습니다. 복원 절차는 같고, 받는 이미지 파일만 다릅니다.

> **주의:** 복원하면 제어기의 NVMe와 QSPI가 **모두 이 이미지로 덮어써집니다.**
> 제어기에 필요한 데이터가 있다면 먼저 다른 곳에 옮겨 두세요.

## 이미지 선택

| | 기본 버전 | 블록 코딩 버전 |
|---|---|---|
| 이미지 파일 | `WeGo_LimoPro_OrinNano_20261008.tar` | `WeGo_LimoPro_OrinNano_BlockCoding_20261125.tar` |
| 크기 | 26 GB (28,066,498,560 바이트) | 25 GB (26,760,151,040 바이트) |
| 다운로드 | [Google Drive][drive-basic] | [Google Drive][drive-blockcoding] |
| 소프트웨어 기준일 | 2026년 11월 2일 | 2026년 11월 25일 |
| 내용 | LIMO Pro 기본 환경 | 기본 버전 + **WeGo 블록 코딩** |
| 백업한 모듈 리비전 | H.1 | L.1 |

- 블록 코딩 수업이나 블록 코딩 앱이 필요하면 **블록 코딩 버전**을, 그 밖에는 **기본 버전**을 받으세요.
- 각 이미지에는 기준일 이후에 나온 소프트웨어 업데이트가 들어 있지 않습니다. 복원한 뒤 따로 반영해야 합니다.

### SHA256

| 이미지 파일 | SHA256 |
|---|---|
| `WeGo_LimoPro_OrinNano_20261008.tar` | `8da4e5d60e25548c595138c8a7ea86239dd05433e669fbb7a47e1c75d1de9ed1` |
| `WeGo_LimoPro_OrinNano_BlockCoding_20261125.tar` | `44ad4dde1a93e7290e288a818faff32430c69cc672409ce6aca3edbae70c9db7` |

같은 값이 저장소의 `SHA256SUMS` 파일에도 들어 있습니다.

### 공통 정보

| 항목 | 값 |
|---|---|
| 대상 모듈 | Jetson Orin Nano 8GB (P3767-0003) |
| 로봇 OS | Jetson Linux R36.4.7 (JetPack 6), 사용자 `wego` |
| QSPI 부트로더 | R36.4.2 |
| 저장 장치 | NVMe (`nvme0n1`), 파티션 15개 |
| 보드 설정 이름 | `jetson-orin-nano-devkit-super` |
| 복원 도구 | NVIDIA Jetson Linux R36.4.4 BSP |

### 블록 코딩 버전에서 달라진 점

기본 버전과 비교하면 루트 파일시스템(p1)만 다릅니다. 파티션 배치, 부트 파티션, QSPI 부트로더는 같습니다.

- **WeGo 블록 코딩 추가**
  - 앱: `~/Desktop/wego_block_coding-0.0.1-arm64/`
  - 실행: `~/Desktop/run_wego_block_coding.sh`
  - 작업 공간: `~/WeGoBlockCoding_ws/`
  - 설치 스크립트: `~/block_coding_limo_arm.sh`
- **블록 코딩 작업 공간 아이콘 깨짐 수정**
  - 증상: 작업 공간 오른쪽 아래 아이콘(확대·축소·가운데 정렬·휴지통)이 깨져 보임
  - 원인: 앱이 아이콘 그림(`sprites.png`)을 외부 서버(`blockly-demo.appspot.com`)에서 받는데, 서버에서 파일이 삭제됨
  - 수정: 앱에 들어 있는 그림을 쓰도록 변경 (인터넷 연결 불필요)

## 준비물

- **호스트 PC:** x86_64 Ubuntu 22.04 (가상머신은 권장하지 않습니다)
- **디스크 여유 공간:** 80 GB 이상 (이미지 약 26 GB + 압축 해제 약 26 GB + BSP)
- **USB-C 데이터 케이블:** 충전 전용 케이블은 사용할 수 없습니다.
- **점퍼 케이블:** 리커버리 모드 진입용 (FC REC–GND)
- **인터넷 연결:** BSP와 이미지 다운로드용

## 전체 순서

```
1. 저장소 받기  →  2. BSP 준비  →  3. 보드 검사 완화 패치  →  4. 이미지 다운로드·검증
→  5. 이미지 배치  →  6. 리커버리 모드 연결  →  7. 복원 실행  →  8. 재부팅·확인
```

전체 약 1\~2시간 걸리며, 대부분은 다운로드 시간입니다. 복원 자체는 30\~40분 정도 걸립니다.
2\~3단계는 호스트 PC마다 처음 한 번만 하면 됩니다.

---

## 1. 저장소 받기

```bash
cd ~
git clone https://github.com/WeGo-Robotics/limo-pro-orin-nano-restore.git WeGo_LimoPro_OrinNano_Restore
```

## 2. NVIDIA BSP 준비

복원 도구가 들어 있는 NVIDIA Jetson Linux **R36.4.4** BSP를 준비합니다.

```bash
mkdir -p ~/jetson && cd ~/jetson

# BSP와 샘플 루트 파일시스템 다운로드
wget https://developer.nvidia.com/downloads/embedded/l4t/r36_release_v4.4/release/Jetson_Linux_r36.4.4_aarch64.tbz2
wget https://developer.nvidia.com/downloads/embedded/l4t/r36_release_v4.4/release/Tegra_Linux_Sample-Root-Filesystem_r36.4.4_aarch64.tbz2

# 압축 해제
tar xf Jetson_Linux_r36.4.4_aarch64.tbz2
sudo tar xpf Tegra_Linux_Sample-Root-Filesystem_r36.4.4_aarch64.tbz2 -C Linux_for_Tegra/rootfs/

# 의존 패키지 설치 및 바이너리 적용
cd Linux_for_Tegra
sudo ./tools/l4t_flash_prerequisites.sh
sudo ./apply_binaries.sh
```

다운로드 주소가 바뀌었다면 [Jetson Linux R36.4.4 페이지](https://developer.nvidia.com/embedded/jetson-linux-r3644)에서
**Driver Package (BSP)** 와 **Sample Root Filesystem** 을 받으세요.

## 3. 보드 검사 완화 패치 (필수)

NVIDIA 복원 스크립트는 이미지를 백업한 모듈과 복원할 모듈의 **리비전까지 같아야** 복원을 진행합니다.
WeGo 이미지는 기본 버전을 H.1 모듈에서, 블록 코딩 버전을 L.1 모듈에서 백업했습니다.
리비전이 다른 제어기에 구우면 다음 오류가 나고 복원이 중단됩니다.

```
You are trying to flash images from a board model that does not
match the current board you're flashing onto.
```

저장소에 들어 있는 패치 스크립트로 비교 조건을 **보드 번호(3767)와 SKU(0003)만** 보도록 바꿉니다.
Orin Nano 8GB가 아닌 모듈은 이 패치 후에도 그대로 막힙니다.

```bash
cd ~/WeGo_LimoPro_OrinNano_Restore
sudo ./patch_board_check.sh ~/jetson/Linux_for_Tegra
```

`[완료] 보드 검사 완화 적용` 또는 `[완료] 이미 적용되어 있습니다`가 나오면 됩니다.

패치는 `Linux_for_Tegra/tools/backup_restore/nvrestore_partitions.sh`의 보드 비교 줄 하나만 바꿉니다.
원본 파일은 같은 폴더에 `nvrestore_partitions.sh.orig`로 보관됩니다.

```bash
# 원본: 보드 정보 전체(리비전 포함)가 같아야 함
if [[ "${FIELDS[2]}" == "${BOARD_SPEC}" ]]; then
# 변경: 보드 번호와 SKU만 비교 (예: 3767-301-0003-L.1-... → 3767-0003)
if [[ "$(echo "${FIELDS[2]}" | cut -d- -f1,3)" == "$(echo "${BOARD_SPEC}" | cut -d- -f1,3)" ]]; then
```

## 4. 이미지 다운로드 및 검증

### 다운로드

1. [이미지 선택](#이미지-선택) 표에서 필요한 버전의 Google Drive 링크를 엽니다.
   - 기본 버전: [Google Drive][drive-basic]
   - 블록 코딩 버전: [Google Drive][drive-blockcoding]
2. **다운로드**를 누릅니다.
3. 파일이 커서 바이러스 검사를 할 수 없다는 안내가 나오면 **무시하고 다운로드**를 누릅니다. 이 안내가 나오는 것은 정상입니다.
4. 받은 파일을 `~/WeGo_LimoPro_OrinNano_Restore/` 폴더로 옮깁니다.

이후 명령에서 쓰도록 받은 이미지 이름을 `IMG` 변수에 넣어 둡니다. **둘 중 하나만** 실행하세요.

```bash
# 기본 버전
IMG=WeGo_LimoPro_OrinNano_20261008.tar

# 블록 코딩 버전
IMG=WeGo_LimoPro_OrinNano_BlockCoding_20261125.tar
```

```bash
mv ~/Downloads/$IMG ~/WeGo_LimoPro_OrinNano_Restore/
```

> 터미널을 새로 열면 `IMG` 변수가 사라집니다. 그때는 위 `IMG=...` 줄을 다시 실행하세요.

### 검증

```bash
cd ~/WeGo_LimoPro_OrinNano_Restore
sha256sum -c --ignore-missing SHA256SUMS
```

받은 이미지에 대해 `...tar: OK`가 나와야 합니다. (받지 않은 다른 버전은 `--ignore-missing` 옵션으로 건너뜁니다.)
`FAILED`가 나오면 파일이 손상된 것이므로 다시 받으세요. 26 GB 파일이라 검증에 몇 분 걸립니다.

## 5. 이미지 배치

이미지를 BSP의 복원 폴더(`tools/backup_restore/images`)에 풉니다.
복원 스크립트는 **`images` 폴더에 들어 있는 이미지**를 굽습니다.

```bash
cd ~/jetson/Linux_for_Tegra/tools/backup_restore

# 이전에 넣어 둔 이미지가 있으면 다른 이름으로 옮겨 둡니다
[ -d images ] && sudo mv images images_old_$(date +%Y%m%d%H%M)

sudo mkdir images
sudo tar xf ~/WeGo_LimoPro_OrinNano_Restore/$IMG -C images/
ls images/
```

다음 파일들이 `images` 폴더 **바로 아래**에 있어야 합니다.

```text
nvpartitionmap.txt   nvme0n1p1.tar.zst   QSPI0.img
nvme0n1_gptmbr.img   nvme0n1_gptbackup.img   nvme0n1p2_bak.img ... nvme0n1p15_bak.img
```

`images/WeGo_.../`처럼 폴더가 한 단계 더 생기면 안 됩니다.

어떤 버전이 들어 있는지는 `nvme0n1p1.tar.zst` 크기로 구분할 수 있습니다.

| `ls -l images/nvme0n1p1.tar.zst` 크기 | 버전 |
|---|---|
| 27,628,831,155 | 기본 버전 |
| 26,322,488,768 | 블록 코딩 버전 |

> 압축 해제가 끝나면 원본 `.tar`는 지워도 됩니다. 다른 제어기에도 구울 예정이면 남겨 두세요.
> 한 번 풀어 둔 `images` 폴더로 제어기 여러 대를 차례로 복원할 수 있습니다.

## 6. 제어기를 리커버리 모드로 연결

### 리커버리 모드 진입

[LIMO PRO 소프트웨어 업데이트 가이드](https://goofy-pleasure-a84.notion.site/2ce09b2ac4bf8044b9bcf9b339c7ce5a)의
**STEP.2 JetPack 업그레이드**를 **4번까지** 진행해 리커버리 모드로 진입합니다.

1. NVIDIA SDK Manager를 설치합니다.
2. SDK Manager를 실행합니다.
3. 점퍼 케이블로 상위 제어기 핀의 **FC REC**와 **GND**를 연결합니다.
4. C to USB 케이블로 상위 제어기와 노트북을 연결하고 전원을 넣어 **Recovery 모드**로 진입합니다.

> 제어기를 LIMO에서 분리해야 핀에 접근할 수 있다면, 같은 가이드의 **STEP.1 상위 제어기 분리**를 먼저 진행하세요.
> 이 저장소의 복원은 SDK Manager 대신 7단계의 복원 명령을 사용합니다.
> 그래서 가이드 4번 이후의 SDK Manager 단계(장치 선택, Jetson Linux 설치)는 **진행하지 않습니다.**

### 리커버리 모드 확인

이 저장소에 들어 있는 확인 스크립트를 실행합니다.

```bash
cd ~/WeGo_LimoPro_OrinNano_Restore
./check_recovery.sh        # 한 번 확인
./check_recovery.sh -w     # 리커버리 모드가 확인될 때까지 2초마다 다시 확인
```

| 출력 | 의미 |
|---|---|
| `[정상] 리커버리 모드: Jetson Orin Nano 8GB (0955:7523)` | 복원을 진행하면 됩니다. |
| `[없음] NVIDIA 장치가 보이지 않습니다` | 케이블, 전원, FC REC-GND 점퍼를 확인합니다. |
| `[아님] 제어기가 일반 부팅 상태입니다` | 점퍼가 연결되지 않은 채 부팅된 상태입니다. 점퍼를 연결하고 전원을 다시 넣습니다. |
| `[주의] ... 이 이미지 대상 모듈이 아닙니다` | Orin Nano 8GB가 아닙니다. **진행하지 마세요.** |
| `[주의] NVIDIA 장치가 여러 대 연결되어 있습니다` | 제어기 한 대만 연결합니다. |

스크립트 없이 직접 확인하려면 다음 명령을 실행합니다.

```bash
lsusb | grep -i nvidia
```

`0955:7523 ... APX`가 보이면 리커버리 모드입니다.

```text
Bus 001 Device 010: ID 0955:7523 NVIDIA Corp. APX
```

## 7. 복원 실행

기본 버전과 블록 코딩 버전 모두 같은 명령입니다. `images` 폴더에 들어 있는 이미지가 구워집니다.

```bash
cd ~/jetson/Linux_for_Tegra
sudo ./tools/backup_restore/l4t_backup_restore.sh -e nvme0n1 -r jetson-orin-nano-devkit-super
```

- `-r`은 복원 모드입니다. `-b`(백업 모드)와 헷갈리지 마세요. `-b`로 실행하면 `images` 폴더의 이미지가 제어기 내용으로 **덮어써집니다.**
- 보드 설정 이름은 반드시 `jetson-orin-nano-devkit-super`를 사용하세요.
- 진행 중에는 **USB 케이블과 전원을 절대 빼지 마세요.**

### 진행 단계

| 단계 | 터미널 메시지 | `lsusb` 상태 |
|---|---|---|
| 1. 복원용 임시 시스템 생성 | `Step 1: Generate flash package` | `0955:7523 APX` |
| 2. 임시 시스템 전송 | `Step 2: Boot the device with flash initrd image` | `0955:7523 APX` |
| 3. 임시 시스템 부팅 | `Step 3: Start the flashing process` | 잠시 사라짐 → `0955:7035 Linux for Tegra` |
| 4. NVMe·QSPI에 이미지 쓰기 | `Device has booted into initrd`, `Cleaning up...` | `0955:7035 Linux for Tegra` |
| 5. 체크섬 검증 후 종료 | 복원 완료 메시지 | `0955:7035` 유지 |

- 3단계에서 USB 장치가 잠깐 사라지는 것은 정상입니다.
- 4단계의 `Cleaning up...`은 오류가 아닙니다.
- 단계별 상세 로그는 `Linux_for_Tegra/initrdlog/flash_*.log`에 남습니다.

## 8. 재부팅 및 확인

스크립트가 끝나도 제어기는 **자동으로 재부팅되지 않습니다.**

1. FC REC-GND 점퍼 케이블을 뺍니다.
2. 제어기 전원을 껐다 켜거나 리셋 버튼을 누릅니다.
3. NVMe로 부팅되면 LIMO Pro 환경(사용자 `wego`)으로 시작됩니다.

### 부팅 후 확인

| 확인 항목 | 방법 | 정상 결과 |
|---|---|---|
| 로그인 | 사용자 `wego`로 로그인 | 바탕화면이 나옴 |
| 부트로더 버전 | `sudo nvbootctrl dump-slots-info` | `Current version: 36.4.2` |
| OS 버전 | `head -1 /etc/nv_tegra_release` | `R36 (release), REVISION: 4.7` |
| 블록 코딩 (블록 코딩 버전만) | `~/Desktop/run_wego_block_coding.sh` | 앱이 열리고, 작업 공간 오른쪽 아래 아이콘이 정상으로 보임 |

---

## (선택) 재부팅 전 복원 결과 확인

복원 스크립트가 끝난 직후, 재부팅하기 전에 호스트 PC에서 확인할 수 있습니다.

```bash
S="sshpass -p root ssh -q -oStrictHostKeyChecking=no -oUserKnownHostsFile=/dev/null root@fc00:1:1::2"

# 파티션 15개, p1 약 117.8G
$S 'lsblk /dev/nvme0n1'

# 루트 파일시스템 확인
$S 'd=$(mktemp -d); mount -o ro /dev/nvme0n1p1 $d && { head -1 $d/etc/nv_tegra_release; ls $d/home/wego | grep -i block; df -h $d | tail -1; umount $d; }'
```

정상이라면 `R36 (release), REVISION: 4.7`이 나옵니다.
블록 코딩 버전이면 `block_coding_limo_arm.sh`, `WeGoBlockCoding_ws`도 함께 나옵니다. (기본 버전은 이 두 줄이 없습니다.)

제어기 로그에 `NFS: state manager: check lease failed`가 반복될 수 있습니다.
복원이 끝나 호스트 PC의 NFS 공유가 닫혀서 생기는 메시지이며, 복원 결과에는 영향이 없습니다.

## 다른 버전으로 바꿔 굽기

같은 호스트 PC에서 다른 버전을 구우려면 `images` 폴더만 바꾸면 됩니다.
지금 `images` 폴더는 지우지 말고 이름을 바꿔 두면, 나중에 다시 이름만 바꿔서 쓸 수 있습니다.

```bash
cd ~/jetson/Linux_for_Tegra/tools/backup_restore

# 예: 지금 기본 버전이 들어 있고, 블록 코딩 버전으로 바꾸는 경우
sudo mv images images_basic                    # 지금 이미지 보관
sudo mkdir images
sudo tar xf ~/WeGo_LimoPro_OrinNano_Restore/WeGo_LimoPro_OrinNano_BlockCoding_20261125.tar -C images/

# 다시 기본 버전으로 돌아갈 때
sudo mv images images_blockcoding
sudo mv images_basic images
```

두 버전을 모두 보관하려면 디스크 여유 공간이 약 55 GB 더 필요합니다.
복원 스크립트는 이름이 정확히 `images`인 폴더만 사용하므로, 굽기 전에 5단계 표로 들어 있는 버전을 확인하세요.

## 문제 해결

| 증상 | 해결 방법 |
|---|---|
| 구글 드라이브에서 다운로드 한도 초과 안내가 나옴 | 하루 다운로드 한도를 넘은 경우입니다. 몇 시간 뒤 다시 시도하세요 |
| `sha256sum -c`에서 `FAILED` | 다운로드가 손상됨 → 다시 받기 |
| `check_recovery.sh`가 `[정상]`을 출력하지 않음 | FC REC-GND 점퍼를 확인하고 전원을 다시 넣기, 데이터 전송용 USB-C 케이블인지 확인 |
| `board model that does not match` 오류로 중단 | 3단계 보드 검사 완화 패치를 적용했는지 확인 (`sudo ./patch_board_check.sh ~/jetson/Linux_for_Tegra`) |
| 복원 중 체크섬 불일치 오류 | `images` 폴더 파일이 손상됨 → 5단계부터 다시 진행 |
| `No index file ... is found` 오류 | `images` 폴더 바로 아래에 `nvpartitionmap.txt`가 있는지 확인 (폴더가 한 단계 더 생기지 않았는지) |
| `Waiting for target to boot-up...`이 계속 반복됨 | USB 포트나 케이블을 바꾸고, 가상머신이 아닌 실제 PC에서 처음부터 다시 시도 |
| SSH 접속 실패 (`fc00:1:1::2`) | `sudo ./tools/l4t_flash_prerequisites.sh`를 다시 실행하고 방화벽 확인 |
| 재부팅 후 다시 리커버리 모드로 들어감 | FC REC-GND 점퍼 케이블을 뺐는지 확인 |
| 원하지 않은 버전이 구워짐 | `images/nvme0n1p1.tar.zst` 크기로 들어 있는 버전 확인 (5단계 표) |
| 블록 코딩 작업 공간 아이콘이 깨져 보임 | 블록 코딩 버전 이미지(2026-11-25)로 구웠는지 확인. 이전에 따로 설치한 블록 코딩 앱에는 이 수정이 없습니다 |

## 저장소 파일

| 파일 | 설명 |
|---|---|
| `README.md` | 이 설명서 |
| `SHA256SUMS` | 두 이미지 파일의 SHA256 체크섬 |
| `check_recovery.sh` | 제어기가 리커버리 모드(Orin Nano 8GB)로 연결됐는지 확인 |
| `patch_board_check.sh` | NVIDIA 복원 스크립트의 보드 리비전 검사 완화 (3단계) |

## 참고

- [LIMO PRO 소프트웨어 업데이트 가이드](https://goofy-pleasure-a84.notion.site/2ce09b2ac4bf8044b9bcf9b339c7ce5a)
- [Jetson Linux R36.4.4](https://developer.nvidia.com/embedded/jetson-linux-r3644)
- NVIDIA 공식 설명서: `Linux_for_Tegra/tools/backup_restore/README_backup_restore.txt`

<!-- 다운로드 링크: 이미지를 새로 올리면 아래 주소만 바꾸면 됩니다. -->
[drive-basic]: https://drive.google.com/file/d/1hRFOESqsSLWrAem05-u29LQXz0JkeL5_/view?usp=drive_link
[drive-blockcoding]: https://drive.google.com/file/d/1-UFaD-_j4MSomaRbQkjWVXrQt6DliB60/view?usp=drive_link
