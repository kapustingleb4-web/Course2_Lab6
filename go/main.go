package main

import (
	"bufio"
	"fmt"
	"os"
	"os/exec"
	"strconv"
	"strings"
)

func db(arg string) bool {
	cmd := exec.Command("bash", "db.sh", arg)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	if err := cmd.Run(); err != nil {
		fmt.Fprintln(os.Stderr, "Ошибка PostgreSQL:", err)
		return false
	}
	return true
}

var input = bufio.NewScanner(os.Stdin)

func field(key, prompt string) bool {
	fmt.Print(prompt, ": ")
	if !input.Scan() {
		return false
	}
	return os.Setenv(key, input.Text()) == nil
}

func form(number int) bool {
	if number == 7 {
		fmt.Print("Добавить 7 примеров? При повторной загрузке появятся дубликаты (да/нет): ")
		if !input.Scan() || input.Text() != "да" {
			fmt.Println("Загрузка отменена")
			return false
		}
		return true
	}
	if number != 8 {
		if !db("1") || !field("REC_ID", "Номер инцидента") {
			return false
		}
	}
	if number == 10 {
		fmt.Print("Подтвердите удаление (да/нет): ")
		if !input.Scan() || input.Text() != "да" {
			fmt.Println("Удаление отменено")
			return false
		}
		return true
	}
	if number == 9 {
		fmt.Println("Enter оставляет прежнее значение, - очищает объект и описание")
	}
	return field("TITLE", "Название") &&
		field("ASSET", "Объект") &&
		field("DETAILS", "Описание") &&
		field("CATEGORY", "Категория (1 ПО, 2 фишинг, 3 НСД, 4 утечка, 5 DoS, 6 политика, 7 прочее)") &&
		field("LEVEL_ID", "Уровень (1 низкий, 2 средний, 3 высокий, 4 критический)") &&
		field("STATE_ID", "Статус (1 новый, 2 в работе, 3 устранён, 4 закрыт)")
}

func run(names []string, choice string) bool {
	for i, name := range names {
		if choice == strconv.Itoa(i+1) {
			fmt.Println(name)
			if i >= 6 && !form(i+1) {
				return false
			}
			return db(choice)
		}
	}
	fmt.Println("Введите число от 0 до 10")
	return false
}

func main() {
	data, err := os.ReadFile("menu.txt")
	names := strings.Split(strings.TrimSpace(string(data)), "\n")
	if err != nil || len(names) != 10 {
		fmt.Fprintln(os.Stderr, "Проверьте menu.txt")
		os.Exit(1)
	}
	if !db("init") {
		os.Exit(1)
	}
	if len(os.Args) == 2 {
		choice := os.Args[1]
		if choice == "--all" {
			for n := 1; n <= 6; n++ {
				if !run(names, strconv.Itoa(n)) {
					os.Exit(1)
				}
			}
			return
		}
		if choice != "0" && !run(names, choice) {
			os.Exit(1)
		}
		return
	}

	for {
		for i, name := range names {
			fmt.Printf("%d. %s\n", i+1, name)
		}
		fmt.Print("0. Выход\nВыбор: ")
		if !input.Scan() || input.Text() == "0" {
			break
		}
		run(names, input.Text())
	}
}
