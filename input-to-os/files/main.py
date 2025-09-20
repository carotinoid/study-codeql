import os
import sys

def get_user_input():
    """
    사용자로부터 파일 이름을 입력받습니다. (Source)
    """
    unsafe_filename = input("파일 이름을 입력하세요: ")
    return unsafe_filename

def process_data(filename):
    """
    입력받은 파일 이름에 접두사를 붙여 가공합니다.
    """
    processed_filename = "processed_" + filename
    return processed_filename

def create_and_write_file(processed_filename):
    """
    가공된 파일 이름으로 파일을 생성하고 내용을 씁니다. (Sink)
    """
    command = f"echo '새로운 파일입니다.' > {processed_filename}"
    print(f"실행될 명령어: {command}")
    
    # os.system() 함수는 외부 명령어를 실행하므로 보안에 민감한 sink입니다.
    os.system(command)
    print(f"'{processed_filename}' 파일이 생성되었습니다.")

def main():
    # 1. 사용자 입력 (Source)
    user_filename = get_user_input()
    
    # 2. 데이터 가공 (Taint Propagation)
    processed_file = process_data(user_filename)
    
    # 3. 위험한 작업 수행 (Sink)
    create_and_write_file(processed_file)

if __name__ == "__main__":
    main()