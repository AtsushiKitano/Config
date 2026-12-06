# .conf

macOS の環境設定を管理する dotfiles リポジトリ。

## ディレクトリ構成

```
.conf/
├── dotfiles/          # $HOME に直接リンクする dotfiles
│   ├── .zshrc / .zshenv / .zsh_*
│   ├── .gitconfig / .gitignore_global
│   ├── .tmux.conf
│   ├── .Brewfile
│   └── mise/          # mise (ランタイム管理)
├── claude/            # Claude Code / Codex の全プロジェクト共通設定 (~/.claude, ~/.codex にリンク)
│   ├── CLAUDE.md             # 共通指示 (Codex では ~/.codex/AGENTS.md)
│   ├── settings.json         # ユーザー設定 (権限・hooks・statusline・plugins)
│   ├── statusline-command.sh
│   ├── hooks/
│   └── skills/               # 自作 Skill (LOCAL.md は端末ローカル・Git 管理外)
├── .claude/           # この .conf リポジトリ専用の Claude Code 設定
├── Emacs/             # Emacs 設定 (init.org が正)
├── Hammerspoon/       # Hammerspoon (入力ソース自動切り替え等)
├── macos/
│   ├── rift/                 # rift (タイリングウィンドウマネージャ)
│   ├── Karabiner/            # Karabiner-Elements
│   ├── macSKK/               # macSKK
│   └── init.sh               # macOS システム設定
└── scripts/           # セットアップスクリプト
```

## 初期セットアップ

### 1. Xcode Command Line Tools

```sh
xcode-select --install
```

### 2. リポジトリをクローン

```sh
git clone <repo-url> ~/.conf
cd ~/.conf
```

### 3. ブートストラップ実行

Homebrew インストールから設定ファイル配置・パッケージインストール・サービス起動まで一括で行う。

```sh
make bootstrap
```

内部では以下の順で実行される。

| ステップ | 内容 |
|---|---|
| `homebrew` | Homebrew 未導入なら公式インストーラを実行 |
| `link-pre` | `.Brewfile` と mise 設定を先に symlink (次の `install` がこれらを必要とするため) |
| `install` | `scripts/brew.sh` (`brew bundle`) と `scripts/mise.sh` (`mise install`) を実行 |
| `link` | Emacs (init.org → init.el を tangle) ほか全設定の symlink を張る |
| `emacs-install` | `emacs --batch` で `init.el` を読み込み、leaf 管理パッケージ (約 150 個) を MELPA から事前ダウンロード |
| `macos-defaults` | キーリピート速度・Dock・スクリーンショット保存先など macOS システム設定を適用 |
| `services` | rift を launchd サービスとして起動 |

### 4. Git のローカル専用設定

`dotfiles/.gitconfig` の `user.email` はサンプル値（`you@example.com`）。実際の値は Git 管理外の
`~/.gitconfig.local` に書く（`.gitconfig` の末尾で include され、上書きされる）。

```sh
git config --file ~/.gitconfig.local user.email "<メールアドレス>"
```

Emacs の GitHub Issue 取り込みで使う repo の初期値（`my/org-issue-default-repo`）もサンプル値なので、
必要なら `~/.emacs.d/secrets.el` で `setq` する。

### 5. Claude Code / Codex のローカル専用設定

`make link` で `~/.claude`・`~/.codex` へのリンクは張られる。勤務先の情報など公開リポジトリに置けない値は
`claude/skills/<name>/LOCAL.md`（Git 管理外）に保存する。

`explanation-slides` は初回実行時に HTML 資料の登録先リポジトリ（とローカル clone の場所）を尋ね、
回答を `LOCAL.md` に保存して 2 回目以降はそれを使う。旧 PC の `LOCAL.md` をコピーしておけば質問は省略される
（clone の場所が変わった場合はそこだけ再確認される）。書式は `LOCAL.example.md` を参照。

`scripts/brew.sh` の冒頭で外部 tap (`acsandmann/tap`, `d12frosted/emacs-plus` 等) は自動で `brew trust` され、`HOMEBREW_CASK_OPTS="--force"` により手動インストール済みアプリと衝突しても上書きされる。

---

## make ターゲット一覧

```sh
make bootstrap      # 新規 Mac: homebrew + link-pre + install + link + emacs-install + macos-defaults + services
make sync           # 既存 Mac: link + install + emacs-install + macos-defaults + services
make setup          # link のみ (パッケージインストールなし)
make link           # 全シンボリックリンクを作成
make emacs-install  # init.el を batch で読み込み leaf パッケージを事前ダウンロード
make macos-defaults # macOS システム設定を適用
make install        # Homebrew + mise インストール
make services       # rift を起動
```

```sh
make setup-slack    # Slack 認証情報を ~/.authinfo に書き込む
make setup-context7 # Context7 の API キーを 1Password から読み、Claude Code の MCP に登録する
```

リンクは個別に実行することもできる。

```sh
make link-dotfiles    # dotfiles/.??* → $HOME
make link-emacs       # Emacs/init.el, early-init.el → ~/.emacs.d/
make link-rift        # macos/rift/config.toml → ~/.config/rift/
make link-karabiner   # karabiner.json → ~/.config/karabiner/
make link-kitty       # kitty.conf → ~/.config/kitty/
make link-mise        # mise/config.toml → ~/.config/mise/
make link-macskk      # macSKK ルール (AZIK+矢印) → macSKK サンドボックスコンテナの Settings/
make link-hammerspoon # Hammerspoon/ → ~/.hammerspoon
make link-claude      # claude/ の CLAUDE.md・settings.json・statusline・hooks・skills → ~/.claude/
make link-codex       # claude/CLAUDE.md → ~/.codex/AGENTS.md、claude/skills/* → ~/.codex/skills/
```

---

## ツール別メモ

### zsh

`~/.zshrc` が各設定ファイルを読み込む構成。

| ファイル | 役割 |
|---|---|
| `.zshrc` | エントリーポイント。各ファイルを source する |
| `.zshenv` | 環境変数 |
| `.zsh_main` | PATH など基本設定 |
| `.zsh_alias` | エイリアス |
| `.zsh_function` | zsh 関数 |
| `.zsh_option` | setopt などオプション設定 |

### Emacs

**`init.org` のみ編集する。`init.el` / `early-init.el` は直接編集しない (自動生成)。**

`init.org` を編集したら `make link-emacs` でタングルする。
`emacs --batch` で `init.org` を org-babel-tangle し、`~/.emacs.d/init.el` と
`~/.emacs.d/early-init.el` を上書きする。

```sh
make link-emacs
```

native compilation (`libgccjit`) は Homebrew の `gcc` が新しくなると
`emutls_w` を見つけられなくなるため、`early-init.el` で `LIBRARY_PATH` を
自動補完している (`init.org` の「native-comp のリンカパス (macOS)」セクション)。
新規 Mac でも emacs-plus 依存の `gcc` / `libgccjit` がインストールされれば
自動で機能する。

#### パッケージの再現

`leaf` で管理する MELPA パッケージは `make emacs-install` で `emacs --batch`
経由で事前インストールできる。`make bootstrap` / `make sync` の中で自動的に
呼び出されるので、新規 Mac でも初回起動時に体感ラグなく利用できる。

```sh
make emacs-install   # ~/.emacs.d/elpa/ に leaf 宣言済みパッケージを一括取得
```

なお `~/.emacs.d/elpa/` および `~/.emacs.d/eln-cache/` は OS / アーキテクチャ
依存のため repo には含めない。`make emacs-install` で都度ダウンロード・
ネイティブコンパイルを再現する。

### rift (タイリングウィンドウマネージャ)

`make link-rift` で `macos/rift/config.toml` が `~/.config/rift/config.toml` にリンクされる。

`make services` で launchd サービスとして起動する。

```sh
make link-rift   # 設定ファイルをリンク
make services    # rift service install && start
```

設定ファイルは `hot_reload = true` のため、`macos/rift/config.toml` を編集すると
自動で反映される。手動でリロードする場合は `Meta + Ctrl + R`。

特定の仮想ウィンドウ（space）で tiling が効かなくなった場合は、サービスを
再起動すると復旧することがある。

```sh
rift service restart   # launchd サービスを再起動 (kickstart -k)
```

#### キーバインド (主要)

| キー | 動作 |
|---|---|
| `cmd + h/j/k/l` | フォーカス移動 |
| `cmd + shift + h/j/k/l` | ウィンドウ移動 |
| `cmd + s` | フルスクリーン |
| `cmd + shift + f` | ネイティブフルスクリーン |
| `cmd + t` | フロート切り替え |
| `cmd + e` | 分割方向切り替え |
| `cmd + 1〜4` | ワークスペース切り替え |
| `cmd + shift + 1〜4` | ウィンドウをワークスペースへ移動 |

#### 入力ソース自動切り替え

Hammerspoon (`Hammerspoon/init.lua`) が `hs.window.filter` でウィンドウフォーカスを監視し、
Emacs フォーカス時は ABC (英字)、それ以外は macSKK に自動切り替えする。
`make link-hammerspoon` + Hammerspoon の Reload Config で有効になる。

### Slack (emacs-slack)

Emacs から Slack を使うための初期設定。

#### 1. トークンの取得

ブラウザで `https://app.slack.com` を開き、開発者ツール（`Cmd+Option+I`）を起動する。

**トークン (`xoxc-`)**: Console タブで以下を実行してコピーする。

```javascript
JSON.parse(localStorage.localConfig_v2).teams[Object.keys(JSON.parse(localStorage.localConfig_v2).teams)[0]].token
```

**Cookie (`xoxd-`)**: Application タブ → Cookies → `https://app.slack.com` → 名前が `d` の行の Value をコピーする。

#### 2. 認証情報の設定

スクリプトで対話的に `~/.authinfo` に書き込む。

```sh
make setup-slack
```

プロンプトに従い、メールアドレス・トークン・Cookie を入力する。

#### 3. Emacs から接続

Emacs を起動し `C-c s s` で接続する。

#### キーバインド

| キー | 用途 |
|---|---|
| `C-c s s` | 接続 |
| `C-c s c` | チャンネルを開く |
| `C-c s m` | DM を開く |
| `C-c C-j` | メッセージ入力欄を開く（バッファ内） |
| `C-c C-c` | メッセージ送信（入力欄内） |

---

### mise (ランタイム管理)

インストール済みランタイムは `dotfiles/mise/config.toml` で管理。

```toml
[tools]
node    = "25.2.1"
python  = "3.12.4"
```

`make install` 実行時に `mise install` が走り、記載されたバージョンが自動インストールされる。
