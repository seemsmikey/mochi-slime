#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <flutter_windows.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(80, 60);
  Win32Window::Size size(468, 840);

  // The default window is 468 x 840 logical pixels. On smaller screens, or at
  // high display scaling, that can be taller than the monitor's work area and
  // push the bottom navigation under the taskbar. Shrink it to fit and centre
  // it in the work area instead. Win32Window::Create scales these logical
  // values by the monitor DPI.
  RECT work_area = {};
  if (::SystemParametersInfo(SPI_GETWORKAREA, 0, &work_area, 0)) {
    const POINT target = {static_cast<LONG>(origin.x),
                          static_cast<LONG>(origin.y)};
    const HMONITOR monitor =
        ::MonitorFromPoint(target, MONITOR_DEFAULTTONEAREST);
    const double scale = FlutterDesktopGetDpiForMonitor(monitor) / 96.0;
    const double margin = 16 * scale;
    const double work_width = (work_area.right - work_area.left) - margin;
    const double work_height = (work_area.bottom - work_area.top) - margin;

    size.width = std::min(
        size.width, static_cast<unsigned int>(std::max(320.0, work_width / scale)));
    size.height = std::min(
        size.height, static_cast<unsigned int>(std::max(480.0, work_height / scale)));
    origin.x = static_cast<unsigned int>(
        std::max(0.0, work_area.left / scale + (work_width / scale - size.width) / 2));
    origin.y = static_cast<unsigned int>(
        std::max(0.0, work_area.top / scale + (work_height / scale - size.height) / 2));
  }

  if (!window.Create(L"Mochi the Slime", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
