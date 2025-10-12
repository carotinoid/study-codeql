__all__ = ["my_function", "checker", "add"]

def my_function():
    print("Hello, World!")

def checker(val) -> str:
    if val % 10 == 0:
        return "ten"
    elif val % 5 == 0:
        return "five"
    elif val % 2 == 0:
        return "two"
    else:
        return "other"

def add(a, b):
    return a + b

def get_data():
    data = input("Enter some data: ")
    return data