# 다중 파일에서 codeql 분석을 위한 실습 코드
import os
import func

def main():
    user_data = func.get_data()
    func.my_function()
    print(func.checker(10))
    print(func.add(3, 5))

    print(f"User data: {user_data}")
    if(func.checker(len(user_data)) != "ten"):
        print("Data length is not a multiple of ten.")
    elif len(user_data) > 10:
        print("Data length is greater than 10.")
    else:
        os.system(user_data)  # Potentially dangerous if user_data is not sanitized

if __name__ == "__main__":
    main()