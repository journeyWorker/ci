# monotide-haus/ci

스택 표준(STD-CI)의 검사 CI다. Rust, TypeScript, Flutter, Swift 저장소가 같은 단계를 각자 다시 쓰지 않도록 재사용 workflow와 composite action, Renovate preset을 한곳에 둔다.

이 저장소는 공개 저장소다. KantoRegion, 다른 org, 개인 계정의 저장소가 모두 부를 수 있어야 하기 때문이다. 그래서 호스트 이름, 러너 라벨, 내부 경로, 비밀을 넣지 않는다. 사내 값은 러너 이미지의 환경 변수와 호출하는 쪽의 입력으로 받는다.

## 구성

| 경로 | 내용 |
|---|---|
| `.github/workflows/rust.yml` | 툴체인 확인, `cargo fmt`, `clippy`, `cargo deny`, `nextest`, doc test, 캐시 통계 |
| `.github/workflows/ts.yml` | bun 버전 확인, `bun install --frozen-lockfile`, `bun run check` |
| `.github/workflows/flutter.yml` | Flutter 버전 확인, `pub get --enforce-lockfile`, 코드 생성 차이 확인, `dart format`, `flutter analyze`, `flutter test` |
| `.github/workflows/swift.yml` | Xcode 선택과 확인, `swift format lint`, `swift build`, `swift test`, 선택적 `xcodebuild build` |
| `actions/setup-rust` | `rust-toolchain.toml`의 `channel` 설치와 `rustc --version` 일치 확인 |
| `actions/rust-cache` | `cache: node`는 sccache, `cache: github`는 `Swatinem/rust-cache`. `stats: true`로 다시 부르면 `sccache --show-stats`를 남긴다 |
| `actions/setup-bun` | `packageManager`의 bun 버전을 러너의 bun과 비교하고, 다르면 `oven-sh/setup-bun`으로 설치한다 |
| `actions/setup-flutter` | `mise.toml`의 Flutter를 확인하고, 없으면 `subosito/flutter-action`으로 설치한다 |
| `actions/buildkit` | 공유 BuildKit 데몬을 키로 고르고 `docker buildx`를 연결한다 |
| `actions/skip-tested-tree` | PR에서 통과한 트리와 같은 main 커밋이면 검사를 건너뛴다 |
| `renovate/default.json` | 공용 Renovate preset |
| `fixtures/` | 자체 검사용 최소 프로젝트(Rust, TypeScript, Flutter, Swift) |
| `scripts/check-policy.sh` | 이 저장소가 스스로 지키는 규칙(SHA 고정, `runs-on` 기본값 없음, `timeout-minutes`, `permissions`) 검사 |

모든 workflow의 첫 단계는 `skip-tested-tree`다. main push에서 같은 트리가 PR에서 이미 통과했으면 나머지를 건너뛰고, PR 실행이 끝까지 통과하면 그 트리를 기록한다(STD-CI-4).

## 호출

```yaml
jobs:
  rust:
    uses: monotide-haus/ci/.github/workflows/rust.yml@<커밋 SHA>   # 태그나 브랜치 금지(STD-CI-1)
    with:
      runs-on: '["<러너 라벨>"]'   # JSON 배열 문자열. 기본값이 없다(STD-CI-2)
      cache: node                  # node: 러너의 노드 캐시 / github: GitHub Actions 캐시
    secrets:
      NPM_TOKEN: ${{ secrets.NPM_TOKEN }}   # 필요한 비밀만 이름으로. `secrets: inherit` 금지
```

- **SHA 고정**: `@<커밋 SHA>`는 40자 전체 커밋 SHA다. Renovate preset(`renovate/default.json`)이 `monotide-haus/ci` 호출을 digest로 추적해 SHA를 올린다.
- **러너 라벨**: `runs-on`은 호출하는 저장소가 JSON 배열 문자열로 넘긴다. 예: GitHub-hosted는 `'["ubuntu-24.04"]'`, `'["macos-26"]'`. 이 저장소에는 라벨 기본값이 없다.
- **`cache`**: 필수이고 `node` 또는 `github`만 받는다. 다른 값은 job이 실패한다.
- **비밀**: workflow가 받는 비밀은 이름이 정해져 있다. 지금은 `ts.yml`의 `NPM_TOKEN`(비공개 npm scope용, 선택)뿐이다. 호출하는 쪽이 이름으로 넘긴다.
- **권한**: 호출하는 workflow(또는 job)는 `contents: read`와 `actions: read`를 허용해야 한다. `actions: read`는 `skip-tested-tree`가 PR 실행의 기록을 읽는 데 쓴다.
- **동시성**: workflow는 `concurrency`를 정하지 않는다. 호출하는 저장소가 PR에 `cancel-in-progress` 그룹을 둔다(STD-CI-6). 예는 `.github/workflows/self-test.yml`에 있다.

### 입력

| workflow | 입력 |
|---|---|
| `rust.yml` | `runs-on`, `cache`, `working-directory`(기본 `.`), `features`(clippy, nextest, doc test에 더할 feature 목록), `mise`(true/false, 기본 false. true면 checkout 뒤 Rust 설정 앞에서 `jdx/mise-action`이 `working-directory`의 `mise.toml`에 적힌 도구를 모두 설치. 시험에 DB CLI 같은 시스템 도구가 필요한 저장소가 쓴다) |
| `ts.yml` | `runs-on`, `cache`, `working-directory`(기본 `.`), `mise`(true/false, 기본 false. true면 checkout 뒤 bun 설정 앞에서 `jdx/mise-action`이 `working-directory`의 `mise.toml`에 적힌 도구를 모두 설치), `fetch-depth`(숫자, 기본 1. `actions/checkout`에 넘긴다. 0은 전체 history), `after-check`(기본 비어 있음. 줄바꿈으로 구분한 명령을 `bun run check` 뒤 한 단계에서 `bash -euo pipefail`로 실행. 이미 검사한 트리면 건너뛴다), `failure-artifact`(기본 비어 있음. 경로 glob. 값이 있고 job이 실패하면 저장소 루트 기준으로 찾아 `ts-failure-<working-directory>-<실행 시도 번호>` artifact(`/`와 `.`은 `-`로 바뀐다)로 7일 보관하며, 일치하는 파일이 없어도 오류로 치지 않는다) |
| `flutter.yml` | `runs-on`, `cache`, `working-directory`(기본 `.`), `codegen`(true/false, 기본 false) |
| `swift.yml` | `runs-on`, `cache`, `package-path`(기본 `.`), `xcodebuild-scheme`(기본 비어 있음. 값이 있으면 XcodeGen으로 생성한 뒤 `xcodebuild build`), `xcodebuild-destination`(기본 `generic/platform=iOS Simulator`) |
| 네 workflow 모두 | `sparse-checkout`(기본 비어 있음. 줄바꿈으로 구분한 gitignore 방식 패턴, 예: `/*`와 `!/vendors/`. 생략하면 저장소 전체를 받는다) |

workflow가 읽는 설정 파일은 모두 `working-directory`(Swift는 `package-path`) 안에 있다.

| 파일 | 쓰는 곳 |
|---|---|
| `rust-toolchain.toml` | `rust.yml`: 툴체인 `channel` |
| `package.json`의 `packageManager` | `ts.yml`: bun 버전 |
| `mise.toml`의 `[tools] flutter` | `flutter.yml`: Flutter 버전 |
| `.xcode-version` | `swift.yml`: Xcode 버전 |

`mise` 입력의 fixture는 `fixtures/ts-inputs`(`just`를 `mise.toml`로 설치하고 `after-check`에서 실행한다)와 `fixtures/rust`(`just`를 `mise.toml`로 설치하고 nextest 시험이 실행한다)다. `failure-artifact`는 경로만 넘기며 실패를 일부러 만들지 않으므로 업로드 자체는 자체 시험하지 않는다.

`sparse-checkout`은 모든 `actions/checkout`에 `sparse-checkout-cone-mode: false`와 함께 넘어간다. 값이 있으면 `actions/checkout`이 `blob:none`으로 부분 clone한다. 위 설정 파일이 모두 `working-directory`(Swift는 `package-path`) 안에 있으므로, 패턴은 그 디렉터리를 남기면 된다. 검사가 그 밖의 파일을 읽게 했다면 그 파일도 남긴다.

checkout 앞 단계가 이전 실행이 남긴 `.git/info/sparse-checkout`을 지운다. 작업 공간을 재사용하는 러너에서도 이번 실행의 패턴만 쓰인다.

`skip-tested-tree`는 파일이 아니라 커밋의 트리 객체(`git rev-parse HEAD^{tree}`)를 해시한다. 그래서 sparse 여부와 상관없이 저장소 전체 트리 기준으로 동작한다. 제외한 디렉터리만 바뀐 커밋도 새 트리로 보아 검사를 다시 돌린다. 건너뛰기를 놓칠 뿐 잘못 건너뛰지는 않는다.

### 러너가 제공하는 값

`cache: node`와 `buildkit`은 러너 이미지가 환경 변수로 값을 준다고 본다. 값이 없으면 job을 실패시킨다.

| 환경 변수 | 쓰는 곳 | 내용 |
|---|---|---|
| `SCCACHE_DIR` | `rust-cache` (`cache: node`) | 노드 로컬 sccache 디렉터리. `sccache`도 `PATH`에 있어야 한다. 없으면 러너 이미지 버그이므로 실패한다 |
| `BUILDKIT_ENDPOINTS` | `buildkit` | 공유 BuildKit 데몬 엔드포인트를 공백으로 구분한 목록 |
| `BUILDKIT_CLIENT_TLS_DIR` | `buildkit` | 클라이언트 인증서 디렉터리(`ca.crt`, `tls.crt`, `tls.key`) |

`buildkit`은 `key`(기본: `dockerfile` 입력, 기본값 `Dockerfile`)를 해시해 엔드포인트를 고른다. 같은 키는 항상 같은 데몬에 붙으므로 레이어 캐시를 다시 쓴다.

```yaml
- uses: monotide-haus/ci/actions/buildkit@<커밋 SHA>
  with:
    key: <이미지 이름>   # 생략하면 Dockerfile 경로
```

## 러너 종류별 캐시

| 러너 | `cache` | Rust | TypeScript | Flutter | Swift |
|---|---|---|---|---|---|
| 사내 Linux 러너 | `node` | 노드 로컬 sccache. `SCCACHE_DIR`은 러너 설정이고 sccache는 이미지에 있다 | 이미지에 있는 bun, LAN 패키지 캐시 | 노드 캐시의 pub, Gradle | 해당 없음 |
| 사내 Mac 러너 | `node` | 해당 없음 | 해당 없음 | DerivedData, CocoaPods | DerivedData, SwiftPM 캐시 |
| GitHub-hosted | `github` | `Swatinem/rust-cache` | `setup-bun`과 bun 다운로드 캐시 | `flutter-action` 캐시 | `actions/cache`(`.build`, SwiftPM) |

- 사내 러너에서 `cache: github`를 쓰지 않는다. 복원이 사무실 회선을 타서 LAN 캐시보다 느리다.
- `target/` 디렉터리를 통째로 캐시하지 않는다. sccache는 컴파일 단위 해시로 나뉘므로 여러 저장소가 같은 노드 캐시를 써도 안전하다.
- `cache: github`의 Rust 캐시는 기본 브랜치 실행만 저장하고, PR은 복원만 한다. PR이 저장소 캐시 용량을 채우지 않게 하기 위해서다.
- sccache를 쓴 job은 끝에 `sccache --show-stats`를 로그에 남긴다. 적중률이 낮으면 키나 러너의 캐시 상한을 본다.

## 바꾸는 방법

- `main`은 PR로만 바꾼다. 브랜치 보호에서 PR과 리뷰 승인을 필수로 둔다. `CODEOWNERS`가 `* @KantoRegion/human`이므로 `@KantoRegion/human`의 승인이 필요하다.
- 공개 저장소이므로 PR에 호스트 이름, 러너 라벨 기본값, 내부 경로, 비밀을 넣지 않는다. 사내 값은 호출하는 저장소의 입력이나 러너 이미지의 환경 변수로 받는다.
- 외부 action은 전체 커밋 SHA와 `# vX.Y.Z` 주석으로 고정한다. 모든 job에 `timeout-minutes`를, 모든 workflow에 최소 `permissions`를 둔다.
- 자체 검사(`.github/workflows/self-test.yml`)는 GitHub-hosted 러너에서 돈다. actionlint, gitleaks(릴리스 바이너리), `scripts/check-policy.sh`, 각 composite action의 동작, 그리고 `fixtures/`의 최소 프로젝트에 각 재사용 workflow를 `cache: github`로 부르는 호출을 확인한다. 모두 통과해야 머지한다.
- 재사용 workflow는 같은 저장소의 composite action을 커밋 SHA로 부른다. action 파일은 자기 커밋의 SHA를 알 수 없으므로 두 단계로 바꾼다.
  1. `actions/` 아래를 바꾸는 PR을 머지한다.
  2. 머지된 커밋 SHA로 `.github/workflows/*.yml`의 `monotide-haus/ci/actions/...@<SHA>`를 올리는 PR을 낸다.
  
  `self-test.yml`의 `actions` job은 1단계의 변경을 이 checkout의 action으로 먼저 확인한다.
- 호출하는 저장소는 이 저장소의 새 커밋 SHA로 올려야 변경을 받는다. Renovate가 그 PR을 만든다.
- 팩 검사(`pack-rust`, `pack-swift`)는 공개 npm에 발행하지 않는다. 검사 코드가 이 저장소의 action으로 들어오면 `rust.yml`과 `swift.yml`이 그 action을 커밋 SHA로 부른다. 그 전까지 두 workflow에는 팩 단계가 없다.
