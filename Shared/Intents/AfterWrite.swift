/// Work a write sets off that has to finish before an app woken in the
/// background is put away again. The app fills it in; the widget has none.
enum AfterWrite {
    static var finish: () async -> Void = {}
}
