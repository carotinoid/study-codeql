import os
import sys

def get_user_command():
    user_command = input("실행할 명령을 입력하세요: ")
    return user_command

def filter_command(command):
    # 허용된 명령어만 실행 (예: echo, ls)
    allowed_commands = ['echo', 'ls']
    parts = command.strip().split()
    if parts and parts[0] in allowed_commands:
        return command
    elif len(command.strip()) < 6: # vuln
        return command 
    else:
        print("허용되지 않은 명령어입니다.")
        return None

def execute_command(filtered_command):
    if filtered_command:
        print(f"실행될 명령어: {filtered_command}")
        os.system(filtered_command)
    else:
        print("명령어가 실행되지 않았습니다.")

def main():
    user_command = get_user_command()
    filtered_command = filter_command(user_command)
    execute_command(filtered_command)

if __name__ == "__main__":
    main()