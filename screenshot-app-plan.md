# Shatto — Global Hotkey → Capture → Thumbnail Preview (MVP)

## Scope
ตั้ง shortcut ได้ → กด shortcut → capture (เลือกพื้นที่แบบ `screencapture -i`) → โชว์ thumbnail ลอยมุมขวาล่างจอ
ยังไม่รวม drag/copy/copy-path (เฟสถัดไป)

## Library ที่ต้องใช้ (SPM เท่านั้น)
- **[KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts)** (Sindre Sorhus) — global hotkey, native SPM, ไม่มี CocoaPods drama. เพิ่มผ่าน Xcode: `File > Add Package Dependencies` แล้ววาง URL repo
- ไม่มี lib อื่นแล้วสำหรับ MVP นี้ — ที่เหลือใช้ AppKit/SwiftUI/Foundation ล้วน (Process สำหรับเรียก `screencapture`, NSPanel สำหรับ floating preview)

## Project setup
- ใช้ **XcodeGen** (ติดตั้งแล้ว) generate `.xcodeproj` จาก `project.yml` แทนการสร้างผ่าน Xcode GUI — ระบุ target, platform (macOS), Info.plist settings, และ SPM dependency (KeyboardShortcuts) ไว้ใน `project.yml` แล้วรัน `xcodegen generate`
- `project.yml` คือไฟล์เดียวที่ commit ลง git; `.xcodeproj` ที่ generate ออกมาใส่ `.gitignore` ได้เลย เพราะ regenerate ใหม่ได้ตลอด
- ตั้ง `LSUIElement = YES` ใน Info.plist settings (ผ่าน `project.yml`) ถ้าไม่อยากมี icon ใน Dock (เพราะเป็น utility app แบบ Shottr)
- ใช้ `@NSApplicationDelegateAdaptor` เพื่อผูก AppDelegate เข้ากับ SwiftUI App lifecycle (ต้องใช้ตอนจัดการ NSPanel ที่ SwiftUI WindowGroup ทำเองได้ไม่สะดวก)

## MVVM Structure

```
Shatto/
├── App/
│   ├── ShattoApp.swift              // @main, ผูก AppDelegate
│   └── AppDelegate.swift            // เก็บ reference PreviewPanel + ViewModel lifetime
├── Models/
│   └── CaptureResult.swift          // struct: image: NSImage, fileURL: URL, capturedAt: Date
├── ViewModels/
│   └── CaptureViewModel.swift       // ObservableObject: @Published var latestCapture, capture()
├── Views/
│   └── ThumbnailPreviewView.swift   // SwiftUI view แสดง thumbnail
├── Services/
│   ├── HotkeyManager.swift          // wrap KeyboardShortcuts, ประกาศ .Name
│   ├── ScreenCaptureService.swift   // เรียก Process("/usr/sbin/screencapture", ["-i", path])
│   └── PreviewPanelController.swift // NSPanel (borderless, floating) + NSHostingView, จัดตำแหน่งมุมขวาล่าง + auto-hide timer
```

## รายละเอียดแต่ละชั้น

### Model — `CaptureResult`
```swift
struct CaptureResult {
    let image: NSImage
    let fileURL: URL
    let capturedAt: Date
}
```

### Service — `ScreenCaptureService`
- ฟังก์ชัน `capture() async throws -> CaptureResult`
- เรียก `Process` รัน `screencapture -i <tmp path>` (เหมือน bash script เดิม) รอ exit code
- ถ้าไฟล์ถูกสร้าง → โหลดเป็น `NSImage` แล้ว return `CaptureResult`
- ถ้า user กด esc ยกเลิก (ไม่มีไฟล์ output) → throw error เงียบๆ ไม่ต้องโชว์ thumbnail

### Service — `HotkeyManager`
```swift
extension KeyboardShortcuts.Name {
    static let captureRegion = Self("captureRegion")
}
```
- ตั้ง default shortcut ตอน app launch ครั้งแรก (เช่น `⌘⇧2`)
- `KeyboardShortcuts.onKeyUp(for: .captureRegion) { viewModel.capture() }`
- KeyboardShortcuts เก็บค่า user-customized shortcut ให้อัตโนมัติผ่าน UserDefaults อยู่แล้ว ไม่ต้องทำ persistence เอง

### Service — `PreviewPanelController`
- สร้าง `NSPanel` แบบ `.nonactivatingPanel, .borderless`, `level = .floating`
- ฝัง `NSHostingView(rootView: ThumbnailPreviewView(...))`
- คำนวณ `frame.origin` จาก `NSScreen.main.visibleFrame` มุมขวาล่าง (เผื่อ padding ~20pt)
- Timer auto-dismiss (เช่น 5 วิ) หรือ dismiss เมื่อคลิกที่อื่น (เฟสนี้ยังไม่ต้อง handle drag/copy แค่โชว์แล้วปิดเองพอ)

### ViewModel — `CaptureViewModel`
```swift
@MainActor
final class CaptureViewModel: ObservableObject {
    @Published var latestCapture: CaptureResult?
    private let captureService: ScreenCaptureService
    private let panelController: PreviewPanelController

    func capture() async {
        guard let result = try? await captureService.capture() else { return }
        latestCapture = result
        panelController.show(result)
    }
}
```

### View — `ThumbnailPreviewView`
- SwiftUI `Image(nsImage:)` ใส่ใน rounded rect + shadow ให้ดูเหมือน Shottr
- รับ `CaptureResult` เข้ามาแสดงอย่างเดียวในเฟสนี้ (ปุ่ม copy/copy-path ค่อยเพิ่มทีหลัง)

### AppDelegate
- `applicationDidFinishLaunching`: สร้าง `CaptureViewModel` + เรียก `HotkeyManager.register(viewModel:)`
- ไม่ต้องมี main window เลยถ้าตั้ง `LSUIElement` — app จะรันเงียบๆ background รอ hotkey

## Milestone ลำดับทำ
1. เขียน `project.yml` + รัน `xcodegen generate` เพื่อ scaffold project, เพิ่ม KeyboardShortcuts เป็น SPM dependency ใน `project.yml`
2. `ScreenCaptureService` — ทดสอบเรียก `screencapture -i` ได้ผลไฟล์จริง
3. `HotkeyManager` — กด shortcut แล้ว print log ว่า trigger ทำงาน
4. `PreviewPanelController` — โชว์ panel ว่างๆ มุมขวาล่างได้ก่อน (ไม่ผูก capture)
5. เชื่อม ViewModel ทั้งหมดเข้าด้วยกัน: hotkey → capture → panel โชว์รูปจริง
6. Polish: animation เข้า/ออก, auto-dismiss timer

## Project Name Candidates (มีกลิ่นญี่ปุ่น)

| ชื่อ | ที่มา | ทำไมเหมาะ |
|---|---|---|
| **Kiritori** (切り取り) | แปลว่า "ตัด/crop/cutout" | ตรงความหมายที่สุด — screenshot คือการ "ตัดภาพ" ออกมา |
| **Utsuru** (写る) | แปลว่า "ถูกถ่าย/สะท้อนภาพ" | สื่อถึงการจับภาพหน้าจอโดยตรง ออกเสียงสั้นเพราะ |
| **Shatto** ✅ | เล่นคำจาก "Shot" + เสียง しゃっと (คมชัด, ฉับไว) | ฟังดูคล้าย Shottr แต่มีกลิ่นญี่ปุ่นแฝง — **ชื่อที่เลือกใช้** |
| **Kage** (影) | แปลว่า "เงา" | เข้ากับ thumbnail ที่ลอยมีเงา (shadow) ตามที่ออกแบบ UI |

## Project Name: **Shatto** (シャット, อ่านว่า ชัด-โตะ)
