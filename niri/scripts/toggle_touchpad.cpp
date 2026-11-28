#include <iostream>
#include <fstream>
#include <string>
#include <regex>
#include <cstdlib>

int main() {
    const char* home = std::getenv("HOME");
    if (!home) return 1;

    std::string config_path = std::string(home) + "/.config/niri/config.kdl";
    
    std::ifstream infile(config_path);
    if (!infile.is_open()) {
        std::cerr << "Не удалось открыть файл конфига\n";
        return 1;
    }

    std::string content((std::istreambuf_iterator<char>(infile)), std::istreambuf_iterator<char>());
    infile.close();

    // Ищем блок touchpad { ... }
    std::smatch match;
    std::regex touchpad_regex(R"((touchpad\s*\{)([^}]*)(\}))");

    if (std::regex_search(content, match, touchpad_regex)) {
        std::string header = match[1].str();
        std::string body = match[2].str();
        std::string footer = match[3].str();

        bool is_disabled = false;
        std::string new_body;

        // Если off активен (не закомментирован) в теле touchpad
        std::regex active_off(R"(^\s*off\b)", std::regex_constants::multiline);
        // Если off закомментирован // off
        std::regex commented_off(R"(^\s*//\s*off\b)", std::regex_constants::multiline);

        if (std::regex_search(body, active_off)) {
            // Включаем тачпад (закомментируем off)
            new_body = std::regex_replace(body, active_off, "    // off");
            is_disabled = false;
        } else if (std::regex_search(body, commented_off)) {
            // Выключаем тачпад (раскомментируем off)
            new_body = std::regex_replace(body, commented_off, "    off");
            is_disabled = true;
        } else {
            // Если off отсутствует в теле touchpad, добавляем его первой строкой
            new_body = "\n    off" + body;
            is_disabled = true;
        }

        // Собираем весь текст обратно
        std::string new_content = match.prefix().str() + header + new_body + footer + match.suffix().str();

        std::ofstream outfile(config_path);
        if (!outfile.is_open()) return 1;
        outfile << new_content;
        outfile.close();


        // Уведомление
        if (is_disabled) {
            std::system("notify-send 'Touchpad' 'Disabled' -i input-touchpad");
        } else {
            std::system("notify-send 'Touchpad' 'Enabled' -i input-touchpad");
        }
    } else {
        std::system("notify-send 'Error' 'Секция touchpad { } не найдена в config.kdl'");
    }

    return 0;
}
