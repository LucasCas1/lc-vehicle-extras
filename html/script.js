// ======================================================
// UTIL
// ======================================================
function send(action, data = {}) {
    fetch(`https://${GetParentResourceName()}/${action}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data)
    })
}

// ======================================================
// LUA → NUI
// ======================================================
window.addEventListener('message', (event) => {
    const data = event.data

    if (data.action === 'open') {
        const panel = document.getElementById('panel')
        if (panel) {
            panel.style.display = 'block'
            // Simular atualização de info do veículo (placeholder)
            // No futuro, o Lua pode mandar { model: 'T20', class: 'Super' }
            if (data.vehicleInfo) {
                document.getElementById('vehicle-model').innerText = data.vehicleInfo.model || 'UNKNOWN'
                document.getElementById('vehicle-class').innerText = data.vehicleInfo.class || 'CAR'
            }
        }
    }

    if (data.action === 'close') {
        const panel = document.getElementById('panel')
        if (panel) panel.style.display = 'none'
    }

    // FAROL
    if (data.action === 'updateLightsState') {
        const btn = document.getElementById('light-toggle')
        if (btn) btn.classList.toggle('active', data.active)
    }

    // ASSENTOS
    // ASSENTOS
    if (data.action === 'updateSeatsState') {
        document.querySelectorAll('.seat-btn').forEach(btn => {
            btn.classList.remove('active')
        })

        if (data.active) {
            const btn = document.querySelector(`.seat-btn[data-seat="${data.active}"]`)
            if (btn) btn.classList.add('active')
        }
    }

    // LIMITADOR (Speed)
    if (data.action === 'updateLimiterState') {
        const btn = document.getElementById('limiter')
        if (btn) btn.classList.toggle('active', data.active)
    }

    // MOTOR
    if (data.action === 'updateEngineState') {
        const btn = document.getElementById('engine-toggle')
        if (btn) btn.classList.toggle('active', data.active)
    }

    // SINALIZAÇÃO
    if (data.action === 'updateSignalState') {
        document.getElementById('sig-left')?.classList.toggle('active', data.left)
        document.getElementById('sig-right')?.classList.toggle('active', data.right)
        document.getElementById('hazard')?.classList.toggle('active', data.hazard)
    }

    // JANELAS
    if (data.action === 'updateWindowsState') {
        for (const [win, active] of Object.entries(data.states)) {
            const btn = document.getElementById(`win-${win}`)
            if (btn) btn.classList.toggle('active', active)
        }
    }

    // PORTAS
    if (data.action === 'updateDoorsState') {
        for (const [door, active] of Object.entries(data.states)) {
            const btn = document.getElementById(`door-${door}`)
            if (btn) btn.classList.toggle('active', active)
        }
    }

    // CONFIG DO VEÍCULO (Info, Cores, Disponibilidade)
    if (data.action === 'setupVehicleConfig') {

        // Info + Config
        if (data.info) {
            const modelEl = document.getElementById('vehicle-model')
            const classEl = document.getElementById('vehicle-class')
            if (modelEl) modelEl.textContent = data.info.model || 'Unknown'
            if (classEl) classEl.textContent = data.info.class || 'Unknown'
        }

        if (data.config) {
            // Textos
            if (data.config.title) {
                const el = document.querySelector('.title')
                if (el) el.textContent = data.config.title
            }
            if (data.config.subtitle) {
                const el = document.querySelector('.subtitle')
                if (el) el.textContent = data.config.subtitle
            }

            // Cores
            if (data.config.color) {
                const hex = data.config.color
                document.documentElement.style.setProperty('--primary', hex)

                // Gera a versão Dim (transparente) automaticamente
                const r = parseInt(hex.slice(1, 3), 16)
                const g = parseInt(hex.slice(3, 5), 16)
                const b = parseInt(hex.slice(5, 7), 16)
                document.documentElement.style.setProperty('--primary-dim', `rgba(${r}, ${g}, ${b}, 0.15)`)
            }

            if (data.config.textColor) document.documentElement.style.setProperty('--text-main', data.config.textColor)
            if (data.config.mutedColor) document.documentElement.style.setProperty('--text-muted', data.config.mutedColor)
        }

        // Portas (Desabilitar inexistentes)
        if (data.doors) {
            for (const [door, exists] of Object.entries(data.doors)) {
                const btn = document.getElementById(`door-${door}`)
                if (btn) btn.classList.toggle('disabled', !exists)
            }
        }

        // Assentos
        if (data.seats) {
            for (const [seat, exists] of Object.entries(data.seats)) {
                const btn = document.getElementById(`seat-${seat}`)
                if (btn) btn.classList.toggle('disabled', !exists)
            }
        }

        // Janelas
        if (data.windows) {
            for (const [win, exists] of Object.entries(data.windows)) {
                const btn = document.getElementById(`win-${win}`)
                if (btn) btn.classList.toggle('disabled', !exists)
            }
        }

        // Controle de visualização para Passageiros
        const restrictedCards = ['#card-windows', '#card-doors', '#card-signals', '#card-limiter']

        restrictedCards.forEach(selector => {
            const el = document.querySelector(selector)
            if (el) {
                if (data.isDriver === false) {
                    el.classList.add('disabled-card')
                } else {
                    el.classList.remove('disabled-card')
                }
            }
        })
    }

})

// ======================================================
// TECLAS (MENU ABERTO)
// ======================================================
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' || e.key.toLowerCase() === 'y') {
        send('close')
    }
})

// ======================================================
// CLIQUES
// ======================================================
document.addEventListener('DOMContentLoaded', () => {

    // JANELAS
    document.querySelectorAll('[id^="win-"]').forEach(btn => {
        btn.addEventListener('click', () => {
            const id = btn.id.replace('win-', '')
            send('toggleWindow', { window: id })
        })
    })

    // PORTAS
    document.querySelectorAll('[id^="door-"]').forEach(btn => {
        btn.addEventListener('click', () => {
            const id = btn.id.replace('door-', '')
            send('toggleDoor', { door: id })
        })
    })

    // ASSENTOS
    document.querySelectorAll('.seat-btn').forEach(btn => {
        btn.addEventListener('click', () => {
            const seat = btn.dataset.seat
            if (!seat) return
            send('changeSeat', { seat })
        })
    })

    // FAROL
    const lightToggle = document.getElementById('light-toggle')
    if (lightToggle) {
        lightToggle.addEventListener('click', () => {
            send('toggleLights')
        })
    }

    // LIMITADOR (Auxiliar)
    const limiter = document.getElementById('limiter')
    if (limiter) {
        limiter.addEventListener('click', () => {
            send('toggleLimiter')
        })
    }

    // MOTOR
    const engineBtn = document.getElementById('engine-toggle')
    if (engineBtn) {
        engineBtn.addEventListener('click', () => {
            send('toggleEngine')
        })
    }

    // NEON (REMOVIDO)

    // SINALIZAÇÃO
    document.getElementById('sig-left')?.addEventListener('click', () =>
        send('toggleIndicator', { dir: 'left' })
    )
    document.getElementById('sig-right')?.addEventListener('click', () =>
        send('toggleIndicator', { dir: 'right' })
    )
    document.getElementById('hazard')?.addEventListener('click', () =>
        send('toggleHazard')
    )
})
