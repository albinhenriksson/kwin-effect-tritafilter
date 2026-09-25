/*
    kwin-effect-tritafilter — helskärms-färgfilter med hot-reload av GLSL från disk.
    Baserad på KWins inbyggda colorblindnesscorrection-effekt (Fushan Wen, 2023).

    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "tritafilter.h"

#include "effect/effecthandler.h"

#include <QFileInfo>
#include <QLoggingCategory>
#include <QStandardPaths>

Q_LOGGING_CATEGORY(KWIN_TRITAFILTER, "kwin_effect_tritafilter", QtInfoMsg)

namespace KWin
{

TritaFilterEffect::TritaFilterEffect()
    : OffscreenEffect()
{
    m_shaderPath = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/kwin-tritafilter/tritafilter.frag");

    // Editorer sparar på olika sätt (skriv över, eller skriv temp + rename).
    // Bevaka både filen och katalogen, och debounca.
    m_reloadTimer.setSingleShot(true);
    m_reloadTimer.setInterval(150);
    connect(&m_reloadTimer, &QTimer::timeout, this, [this]() {
        watchShaderFile();
        if (loadShader()) {
            effects->addRepaintFull();
        }
    });
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, &TritaFilterEffect::scheduleReload);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &TritaFilterEffect::scheduleReload);
    watchShaderFile();

    connect(effects, &EffectsHandler::windowAdded, this, &TritaFilterEffect::addWindow);
    connect(effects, &EffectsHandler::windowDeleted, this, &TritaFilterEffect::removeWindow);

    // Om shadern saknas eller inte kompilerar gör effekten ingenting
    // (inga fönster omdirigeras) men fortsätter bevaka filen.
    loadShader();
    effects->addRepaintFull();
}

TritaFilterEffect::~TritaFilterEffect()
{
    effects->makeOpenGLContextCurrent();
}

bool TritaFilterEffect::supported()
{
    return effects->isOpenGLCompositing();
}

void TritaFilterEffect::watchShaderFile()
{
    const QString dir = QFileInfo(m_shaderPath).absolutePath();
    if (QFileInfo::exists(dir) && !m_watcher.directories().contains(dir)) {
        m_watcher.addPath(dir);
    }
    if (QFileInfo::exists(m_shaderPath) && !m_watcher.files().contains(m_shaderPath)) {
        m_watcher.addPath(m_shaderPath);
    }
}

void TritaFilterEffect::scheduleReload()
{
    m_reloadTimer.start();
}

bool TritaFilterEffect::loadShader()
{
    if (!QFileInfo::exists(m_shaderPath)) {
        qCWarning(KWIN_TRITAFILTER) << "Hittar ingen shader på" << m_shaderPath;
        return false;
    }

    effects->makeOpenGLContextCurrent();
    auto shader = ShaderManager::instance()->generateShaderFromFile(ShaderTrait::MapTexture, QString(), m_shaderPath);
    if (!shader) {
        qCWarning(KWIN_TRITAFILTER) << "Shadern kompilerade inte, behåller föregående:" << m_shaderPath;
        return false;
    }

    const bool firstShader = !m_shader;
    for (EffectWindow *w : m_windows) {
        setShader(w, shader.get());
    }
    m_shader = std::move(shader);

    if (firstShader) {
        const auto windows = effects->stackingOrder();
        for (EffectWindow *w : windows) {
            addWindow(w);
        }
    }

    qCInfo(KWIN_TRITAFILTER) << "Laddade" << m_shaderPath;
    return true;
}

void TritaFilterEffect::addWindow(EffectWindow *w)
{
    if (!m_shader || m_windows.contains(w)) {
        return;
    }
    redirect(w);
    setShader(w, m_shader.get());
    m_windows.insert(w);
}

void TritaFilterEffect::removeWindow(EffectWindow *w)
{
    m_windows.erase(w);
}

bool TritaFilterEffect::isActive() const
{
    return !m_windows.empty();
}

void TritaFilterEffect::reconfigure(ReconfigureFlags)
{
    // qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect tritafilter
    // tvingar omladdning från disk.
    watchShaderFile();
    if (loadShader()) {
        effects->addRepaintFull();
    }
}

int TritaFilterEffect::requestedEffectChainPosition() const
{
    return 98; // samma plats som KWins inbyggda färgblindhetskorrigering
}

} // namespace KWin

#include "moc_tritafilter.cpp"
