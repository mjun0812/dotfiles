# Bashとzshのhookからsourceする。バージョンを固定せず、起動ごとのmiseの解決を省く。
installs="${MISE_DATA_DIR:-$HOME/.local/share/mise}/installs"
export PATH="$installs/jq/latest:$installs/shfmt/latest:$installs/github-mjun0812-jafix/latest:$PATH"
