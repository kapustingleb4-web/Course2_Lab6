#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/usr/lib/postgresql/18/bin:$PATH"
export LC_ALL=C.UTF-8
db=../.pgdata6
name=lab6_incidents
exec 9>../.lab6.lock
flock -w 15 9

sql() {
    local out
    if ! out=$(postgres --single -D "$1" "$2" 2>&1) ||
       grep -Eq '(ERROR|FATAL|PANIC):' <<< "$out"; then
        echo "$out" >&2
        exit 1
    fi
    sed -n 's/^backend> //; /^$/d; /^PostgreSQL stand-alone/d;
        / LOG: /d; p' <<< "$out"
}

if [[ ! -e $db ]]; then
    dir=$(mktemp -d ../.init-XXXXXX)
    initdb -D "$dir" -E UTF8 --locale=C.UTF-8 \
        --auth-local=peer --auth-host=scram-sha-256 >/dev/null
    echo "CREATE DATABASE $name;" | sql "$dir" postgres
    tr '\n' ' ' < schema.sql | sql "$dir" "$name"
    mv -T "$dir" "$db"
fi

case "$1" in
    init) echo "База $name готова"; exit 0 ;;
    7)
        query=$(tr '\n' ' ' < 7.sql | sed 's/; *$//')
        ids=$(echo "COPY ($query) TO STDOUT;" | sql "$db" "$name")
        count=$(grep -c '^[0-9]' <<< "$ids" || true)
        echo "Добавлено примеров: $count"
        exit 0 ;;
    [1-6])
        query=$(tr '\n' ' ' < "$1.sql" | sed 's/; *$//')
        rows=$(echo "COPY ($query) TO STDOUT WITH CSV HEADER;" | sql "$db" "$name")
        if [[ $rows == *$'\n'* ]]; then
            column -ts, <<< "$rows"
        elif [[ $1 == 1 ]]; then
            echo "Журнал пуст. Выберите 7 для загрузки примеров или 8 для добавления записи."
        else
            echo "Нет записей"
        fi
        exit 0
        ;;
    8|9|10) ;;
    *) exit 1 ;;
esac


fail() {
    echo "$1" >&2
    exit 1
}

text_value() {
    local encoded
    encoded=$(printf '%s' "$1" | base64 -w0)
    echo "convert_from(decode('$encoded','base64'),'UTF8')"
}

if [[ $1 != 8 ]]; then
    [[ $REC_ID =~ ^[1-9][0-9]{0,9}$ ]] || fail "Неверный номер инцидента"
fi

if [[ $1 != 10 ]]; then
    if [[ $1 == 8 || -n $TITLE ]]; then
        [[ $TITLE =~ [^[:space:]] ]] || fail "Введите название"
    fi
    [[ ${#TITLE} -le 60 && ${#ASSET} -le 40 && ${#DETAILS} -le 120 ]] ||
        fail "Максимум 60 символов в названии, 40 в объекте и 120 в описании"
    [[ $CATEGORY =~ ^[1-7]$ || ( $1 == 9 && -z $CATEGORY ) ]] || fail "Неверная категория"
    [[ $LEVEL_ID =~ ^[1-4]$ || ( $1 == 9 && -z $LEVEL_ID ) ]] || fail "Неверный уровень"
    [[ $STATE_ID =~ ^[1-4]$ || ( $1 == 9 && -z $STATE_ID ) ]] || fail "Неверный статус"
    title=$(text_value "$TITLE")
    asset=$(text_value "$ASSET")
    details=$(text_value "$DETAILS")
fi


if [[ $1 == 9 ]]; then
    [[ -n $TITLE$ASSET$DETAILS$CATEGORY$LEVEL_ID$STATE_ID ]] || fail "Нет изменений"
    [[ -n $ASSET ]] || asset=asset
    [[ -n $DETAILS ]] || details=description
    [[ $ASSET != - ]] || asset="''"
    [[ $DETAILS != - ]] || details="''"
fi

query=$(cat "$1.sql")
query=${query%;}
if [[ $1 != 10 ]]; then
    query=${query//:title/$title}
    query=${query//:asset/$asset}
    query=${query//:details/$details}
    query=${query//:category/${CATEGORY:-category_id}}
    query=${query//:level/${LEVEL_ID:-severity_id}}
    query=${query//:status/${STATE_ID:-status_id}}
fi
if [[ $1 != 8 ]]; then query=${query//:id/$REC_ID}; fi

id=$(printf 'COPY (%s) TO STDOUT;' "$query" | tr '\n' ' ' | sql "$db" "$name")
[[ -n $id ]] || fail "Инцидент не найден"
case "$1" in
    8) echo "Инцидент №$id добавлен" ;;
    9) echo "Инцидент №$id изменён" ;;
    10) echo "Инцидент №$id удалён" ;;
esac
