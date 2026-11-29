# Rush02 Extended Format

โหมด Extended Format ใส่ขีด `-` ระหว่างหลักสิบกับหลักหน่วย และใช้จุลภาคกับคำว่า `and` เพื่อคั่นคำอ่าน ตัวอย่างเช่น `1001042` อ่านว่า `one million, one thousand and forty-two`

## วิธีรัน

รันจากโฟลเดอร์ `42_Rush02`

```sh
cd ex00
make extended
./rush-02-extended 1001042
```

```text
one million, one thousand and forty-two
```

ถ้าต้องการรูปแบบปกติ ให้ใช้ `make` แล้วรัน `./rush-02 1001042` จะได้ `one million one thousand forty two`

## อ่านเลขจาก stdin

จากโฟลเดอร์ `ex00` ให้รัน `make` แล้วใช้ `./rush-02 -` พิมพ์เลขหนึ่งตัวต่อบรรทัดแล้วกด Enter โปรแกรมจะแสดงคำอ่านทันที กด Ctrl+D ตอนบรรทัดว่างเพื่อจบ

ส่งเลขหลายบรรทัดผ่าน pipe ได้เหมือนกัน

```sh
printf '42\n0\n' | ./rush-02 -
```

```text
forty two
zero
```

ถ้าต้องการใช้ตัวคั่นของ Extended Format ด้วย ให้รัน `make extended` แล้วใช้ `./rush-02-extended -` ทั้งสองโหมดรับพจนานุกรมที่ระบุเองได้ เช่น `./rush-02 custom.dict -`

## โค้ดที่แก้

### `main.c` และ `read_file.c`

เมื่อเจอ `-` โปรแกรมโหลดพจนานุกรมครั้งเดียว แล้วใช้ `read_stdin_line()` อ่าน stdin ด้วย `read()` จนจบทีละบรรทัด โปรแกรมแปลงบรรทัดนั้นก่อนอ่านบรรทัดถัดไป ถ้ารูปแบบเลขผิดจะแสดง `Error` ถ้าหาคำในพจนานุกรมไม่ครบจะแสดง `Dict Error` แล้วอ่านต่อ [ดู main.c](ex00/main.c) · [ดู read_file.c](ex00/read_file.c)

### `group.c`

ใน `convert_tens()` เลขต่ำกว่า 20 ค้นคำจากพจนานุกรมได้เลย สำหรับเลขตั้งแต่ 20 ขึ้นไป ฟังก์ชันส่งคำของหลักสิบให้ `emit()` ก่อน ถ้าหลักหน่วยเป็น 0 จะคืนค่า `1` เช่น `20` ได้ `twenty` พอมีหลักหน่วยและเปิด `format_mode` จะตั้งตัวคั่นเป็น `"-"` ก่อนส่งคำของหลักหน่วย เช่น `42` ได้ `forty-two`

ใน `convert_group()` เมื่อส่งคำของหลักร้อยและคำว่า `hundred` สำเร็จ โค้ดใช้ `n %= 100` เพื่อเก็บเลขที่เหลือ ถ้ามีเศษและเปิดโหมดนี้ จะตั้งตัวคั่นเป็น `" and "` ก่อนเรียก `convert_tens()` เช่น `105` ได้ `one hundred and five` [ดู group.c](ex00/group.c)

### `convert.c`

`convert_groups()` แบ่งเลขทีละ 3 หลักโดยนับจากขวา แล้วส่งเฉพาะกลุ่มที่มีค่าให้ `emit_group()` ฟังก์ชันนี้เลือกตัวคั่นก่อนส่งกลุ่มไปแปลง แล้วต่อด้วยคำบอกหลักอย่าง `thousand` หรือ `million` ถ้ายังมีหลักทางขวา

เมื่อเปิด `format_mode` และมีคำก่อนหน้าแล้ว (`!out->first`) ตัวคั่นระหว่างกลุ่มคือ `", "` เช่น `1200` ได้ `one thousand, two hundred` ถ้าเป็นกลุ่มขวาสุด (`!left`) และค่ากลุ่มอยู่ที่ 1–99 จะใช้ `" and "` เช่น `1005` ได้ `one thousand and five` ส่วนกลุ่ม `000` ถูกข้าม จึงได้ `one million and forty-two` สำหรับ `1000042`

`convert()` เริ่มด้วยตัวคั่นเป็นช่องว่าง แล้วตั้ง `out.format_mode = EXTENDED_FORMAT` โดยค่าเริ่มต้นของ macro คือ `0` [ดู convert.c](ex00/convert.c)

### `rush.h` และ `utils.c`

`t_out` เก็บ `const char *separator` สำหรับคำถัดไป และ `int format_mode` สำหรับเปิดหรือปิดการจัดรูปแบบ ก่อนพิมพ์คำ `emit()` จะใช้ตัวคั่นที่ตั้งไว้เมื่อมีคำก่อนหน้า แล้วรีเซ็ตกลับเป็นช่องว่าง ตัวคั่นพิเศษจึงใช้กับคำถัดไปเพียงคำเดียว [ดู rush.h](ex00/rush.h) · [ดู utils.c](ex00/utils.c)

### `Makefile`

`make extended` สร้างโปรแกรมตามชื่อใน `EXTENDED_NAME` คือ `rush-02-extended` โดยใช้ `EXTENDED_OBJS` ที่แทน `convert.o` ด้วย `convert_extended.o` ซึ่งคอมไพล์จาก `convert.c` ด้วย `-DEXTENDED_FORMAT=1` ทั้งสองโปรแกรมใช้ไฟล์ object อื่นร่วมกัน

`make clean` ลบไฟล์ object รวมถึง `convert_extended.o` ส่วน `make fclean` ลบโปรแกรมทั้งสองตัวด้วย เป้าหมาย `extended` อยู่ใน `.PHONY` จึงเรียกใช้ได้แม้มีไฟล์ชื่อ `extended` [ดู Makefile](ex00/Makefile)
