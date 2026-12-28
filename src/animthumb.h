#ifndef ANIMTHUMB_H
#define ANIMTHUMB_H
#include <KIO/ThumbnailCreator>
#include <QObject>
class AnimThumb : public KIO::ThumbnailCreator
{
    Q_OBJECT
public:
    explicit AnimThumb(QObject *parent, const QVariantList &args);
    ~AnimThumb() override;
    KIO::ThumbnailResult create(const KIO::ThumbnailRequest &request) override;
};
#endif
