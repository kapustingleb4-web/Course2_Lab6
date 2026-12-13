#include <iostream>
#include <fstream>
#include <string>
#include <cstdlib>
using namespace std;

const int N = 10;
string names[N];

bool field(const char* key, string prompt) {
    string value;
    cout << prompt << ": ";
    if (!getline(cin, value)) return false;
    return setenv(key, value.c_str(), 1) == 0;
}

bool form(int number) {
    if (number == 7) {
        string answer;
        cout << "Добавить 7 примеров? При повторной загрузке появятся дубликаты (да/нет): ";
        if (!getline(cin, answer) || answer != "да") {
            cout << "Загрузка отменена\n";
            return false;
        }
        return true;
    }
    if (number != 8) {
        if (system("bash db.sh 1") != 0) return false;
        if (!field("REC_ID", "Номер инцидента")) return false;
    }
    if (number == 10) {
        string answer;
        cout << "Подтвердите удаление (да/нет): ";
        if (!getline(cin, answer) || answer != "да") {
            cout << "Удаление отменено\n";
            return false;
        }
        return true;
    }
    if (number == 9)
        cout << "Enter оставляет прежнее значение, - очищает объект и описание\n";
    return field("TITLE", "Название") &&
           field("ASSET", "Объект") &&
           field("DETAILS", "Описание") &&
           field("CATEGORY", "Категория (1 ПО, 2 фишинг, 3 НСД, 4 утечка, 5 DoS, 6 политика, 7 прочее)") &&
           field("LEVEL_ID", "Уровень (1 низкий, 2 средний, 3 высокий, 4 критический)") &&
           field("STATE_ID", "Статус (1 новый, 2 в работе, 3 устранён, 4 закрыт)");
}

bool run(string choice) {
    for (int i = 0; i < N; i++) {
        if (choice == to_string(i + 1)) {
            cout << names[i] << endl;
            if (i >= 6 && !form(i + 1)) return false;
            string cmd = "bash db.sh " + to_string(i + 1);
            return system(cmd.c_str()) == 0;
        }
    }
    cout << "Введите число от 0 до 10\n";
    return false;
}

int main(int argc, char* argv[]) {
    ifstream menu("menu.txt");
    for (int i = 0; i < N; i++) {
        if (!getline(menu, names[i])) {
            cerr << "Проверьте menu.txt" << endl;
            return 1;
        }
    }
    if (system("bash db.sh init") != 0) return 1;

    string choice;
    if (argc == 2) {
        choice = argv[1];
        if (choice == "--all") {
            for (int i = 1; i <= 6; i++) {
                if (!run(to_string(i))) return 1;
            }
            return 0;
        }
        if (choice == "0") return 0;
        return run(choice) ? 0 : 1;
    }

    while (true) {
        for (int i = 0; i < N; i++)
            cout << i + 1 << ". " << names[i] << '\n';
        cout << "0. Выход\nВыбор: ";
        if (!getline(cin, choice) || choice == "0") break;
        run(choice);
    }
    return 0;
}
