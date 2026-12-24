#!/usr/bin/env bash
# Собирает проект под JDK 11 и запускает на ней JPF.
# Использование: ./jpf.sh [файл.jpf] [доп. аргументы JPF]
# SKIP_BUILD=1 ./jpf.sh  — не пересобирать проект
set -euo pipefail

JPF_CORE="${JPF_CORE:-$HOME/projects/jpf/jpf-core}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${1:-race.jpf}"
[[ $# -gt 0 ]] && shift

# 1. Ищем настоящую JDK 11 (путь + проверка версии, битые пути пропускаются)
find_jdk11() {
  local c
  for c in "${JDK11_HOME:-}" /usr/lib/jvm/java-11-openjdk-* \
           "$HOME"/.jdks/*11* "$HOME"/.sdkman/candidates/java/11*; do
    [[ -n "$c" && -x "$c/bin/java" && -x "$c/bin/javac" ]] || continue
    if "$c/bin/java" -version 2>&1 | grep -q 'version "11\.'; then
      echo "$c"; return 0
    fi
  done
  return 1
}

JDK11="$(find_jdk11 || true)"
if [[ -z "$JDK11" ]]; then
  echo ">> JDK 11 не найдена, ставлю openjdk-11-jdk (нужен sudo)"
  sudo apt-get update && sudo apt-get install -y openjdk-11-jdk
  JDK11="$(find_jdk11)" || { echo "Не удалось найти JDK 11 после установки"; exit 1; }
fi
export JAVA_HOME="$JDK11"
export PATH="$JAVA_HOME/bin:$PATH"
echo ">> JDK 11: $JAVA_HOME"

GRADLE_OPTS_JDK=(
  "-Dorg.gradle.java.home=$JDK11"
  "-Dorg.gradle.java.installations.auto-detect=false"
  "-Dorg.gradle.java.installations.paths=$JDK11"
)

# 2. jpf-core: клонируем и собираем под JDK 11, если ещё не собран
if [[ ! -d "$JPF_CORE" ]]; then
  mkdir -p "$(dirname "$JPF_CORE")"
  git clone https://github.com/javapathfinder/jpf-core.git "$JPF_CORE"
fi
if [[ ! -f "$JPF_CORE/build/RunJPF.jar" ]]; then
  echo ">> Собираю jpf-core под JDK 11"
  (cd "$JPF_CORE" && chmod +x gradlew && ./gradlew buildJars "${GRADLE_OPTS_JDK[@]}")
fi

# 3. site.properties (создаём только если его нет)
SITE="$HOME/.jpf/site.properties"
if [[ ! -f "$SITE" ]]; then
  mkdir -p "$HOME/.jpf"
  printf 'jpf-core = %s\nextensions = ${jpf-core}\n' "$JPF_CORE" > "$SITE"
  echo ">> Создан $SITE"
fi

cd "$PROJECT_DIR"

# 4. Собираем проект под JDK 11
if [[ "${SKIP_BUILD:-0}" != "1" ]]; then
  echo ">> Building project"
  chmod +x gradlew
  ./gradlew classes "${GRADLE_OPTS_JDK[@]}"
fi

# 5. Проверка: все классы проекта не новее Java 11 (major version 55)
bad=0
while IFS= read -r f; do
  m="$(od -An -tu1 -j7 -N1 "$f" | tr -d ' ')"
  if (( m > 55 )); then echo "!! $f: major version $m (нужно <= 55)"; bad=1; fi
done < <(find build/classes -name '*.class')
if (( bad )); then
  echo "Классы скомпилированы новее Java 11. Проверь jvmToolchain(11) и сделай ./gradlew clean classes"
  exit 1
fi

# 6. Запуск JPF на JDK 11 (явный путь, без alias и PATH)
echo ">> Starting jpf: $CONFIG"
exec "$JAVA_HOME/bin/java" -jar "$JPF_CORE/build/RunJPF.jar" "$CONFIG" "$@"