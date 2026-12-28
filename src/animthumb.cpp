#include "animthumb.h"
#include <KPluginFactory>
#include <QDateTime>
#include <QFileInfo>
#include <QImage>
#include <QImageReader>
#include <QMutex>
#include <QMutexLocker>
#include <map>
#include <memory>

// Makai animthumb incremental (estado STATIC no processo do worker):
// - O Dolphin cria um PreviewJob novo por frame; a instancia do creator
//   morre a cada job. Por isso o reader aberto vive em estado estatico
//   do .so, nao em membro de instancia.
// - Avanca 1 frame por tick quando idx==current+1; reusa last quando igual;
//   reposiciona/reabre em saltos.
// - Tetos: arquivo >64MiB retorna fail (sem thumb, nao "estatico");
//   frames >600 truncam o wraparound (documentado, nao silencioso).
// - Chave: path|mtimeMs|size|WxH.
namespace {
struct State {
    std::unique_ptr<QImageReader> reader;
    QImage last;
    int current = -1;
    int count = 0;
    bool anim = false;
    quint64 use = 0;
};
std::map<std::string, std::unique_ptr<State>> &states()
{
    static std::map<std::string, std::unique_ptr<State>> s;
    return s;
}
QMutex &mutex()
{
    static QMutex m;
    return m;
}
quint64 &useCounter()
{
    static quint64 u = 0;
    return u;
}
constexpr qint64 kMaxFileBytes = 64 * 1024 * 1024;
constexpr int kMaxFrames = 600;
constexpr int kMaxOpenReaders = 2;
}

AnimThumb::AnimThumb(QObject *parent, const QVariantList &args)
    : KIO::ThumbnailCreator(parent, args) {}
AnimThumb::~AnimThumb() = default;

KIO::ThumbnailResult AnimThumb::create(const KIO::ThumbnailRequest &request)
{
    const QString path = request.url().toLocalFile();
    if (path.isEmpty()) return KIO::ThumbnailResult::fail();
    const QFileInfo fi(path);
    if (!fi.exists() || fi.size() > kMaxFileBytes) return KIO::ThumbnailResult::fail();

    const QSize target = request.targetSize();
    const QString key = QStringLiteral("%1|%2|%3|%4x%5")
        .arg(path, QString::number(fi.lastModified().toMSecsSinceEpoch()), QString::number(fi.size()),
             QString::number(target.width()), QString::number(target.height()));

    QMutexLocker lock(&mutex());
    auto &map = states();
    auto it = map.find(key.toStdString());
    if (it == map.end()) {
        while (map.size() >= static_cast<size_t>(kMaxOpenReaders)) {
            auto lru = map.begin();
            for (auto i = map.begin(); i != map.end(); ++i)
                if (i->second->use < lru->second->use) lru = i;
            map.erase(lru);
        }
        auto stOwner = std::make_unique<State>();
        State &st = *stOwner;
        st.reader = std::make_unique<QImageReader>(path);
        if (!st.reader->canRead()) return KIO::ThumbnailResult::fail();
        st.count = st.reader->imageCount();
        st.anim = st.reader->supportsAnimation() && st.count > 1;
        if (st.anim && st.count > kMaxFrames) st.count = kMaxFrames;
        if (target.isValid()) {
            QSize sz = st.reader->size();
            if (sz.isValid() && (sz.width() > target.width() || sz.height() > target.height())) {
                sz.scale(target, Qt::KeepAspectRatio);
                st.reader->setScaledSize(sz);
            }
        }
        map.emplace(key.toStdString(), std::move(stOwner));
        it = map.find(key.toStdString());
    }
    State &st = *it->second;
    st.use = ++useCounter();

    int idx = static_cast<int>(request.sequenceIndex());
    if (idx < 0) idx = 0;
    if (st.anim) idx %= st.count; else idx = 0;

    QImage img;
    if (idx == st.current && !st.last.isNull()) {
        img = st.last;
    } else if (idx == st.current + 1) {
        img = st.reader->read();
        if (img.isNull()) return KIO::ThumbnailResult::fail();
    } else {
        if (!st.reader->jumpToImage(idx)) {
            st.reader = std::make_unique<QImageReader>(path);
            if (target.isValid()) {
                QSize sz = st.reader->size();
                if (sz.isValid() && (sz.width() > target.width() || sz.height() > target.height())) {
                    sz.scale(target, Qt::KeepAspectRatio);
                    st.reader->setScaledSize(sz);
                }
            }
            if (!st.reader->canRead()) return KIO::ThumbnailResult::fail();
        }
        for (int i = 0; i <= idx; ++i) {
            img = st.reader->read();
            if (img.isNull()) return KIO::ThumbnailResult::fail();
        }
    }
    if (target.isValid() && (img.width() > target.width() || img.height() > target.height()))
        img = img.scaled(target, Qt::KeepAspectRatio, Qt::SmoothTransformation);
    st.last = img;
    st.current = idx;

    auto res = KIO::ThumbnailResult::pass(img);
    res.setSequenceIndexWraparoundPoint(st.anim ? static_cast<float>(st.count) : 1.0f);
    return res;
}
K_PLUGIN_CLASS_WITH_JSON(AnimThumb, "animthumb.json")
#include "animthumb.moc"
