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

    // NEON
    if (data.action === 'updateNeonState') {
        const neonBtns = document.getElementById('neon-container')?.querySelectorAll('.icon-btn')
        if (neonBtns) {
            neonBtns.forEach(btn => btn.classList.toggle('active', data.active))
        }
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

    // CONFIG DO VEÍCULO (Desabilitar botões inexistentes)
    if (data.action === 'setupVehicleConfig') {
        // Portas
        for (const [door, exists] of Object.entries(data.doors)) {
            const btn = document.getElementById(`door-${door}`)
            if (btn) {
                if (!exists) btn.classList.add('disabled')
                else btn.classList.remove('disabled')
            }
        }
        // Assentos
        for (const [seat, exists] of Object.entries(data.seats)) {
            const btn = document.getElementById(`seat-${seat}`)
            if (btn) {
                if (!exists) btn.classList.add('disabled')
                else btn.classList.remove('disabled')
            }
        }
        // Janelas
        if (data.windows) {
            for (const [win, exists] of Object.entries(data.windows)) {
                const btn = document.getElementById(`win-${win}`)
                if (btn) {
                    if (!exists) btn.classList.add('disabled')
                    else btn.classList.remove('disabled')
                }
            }
        }
    }

})

// ======================================================
// TECLAS (MENU ABERTO)
// ======================================================
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' || e.key === 'F7') {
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

    // NEON (Assumindo que os botões dentro do card 'Neon' ativam o toggle geral)
    // Precisamos identificar os botões de neon. No HTML eles não tinham ID específico, eram .disabled
    // Vamos adicionar um listener genérico para o card de neon ou pegar pelo pai
    const neonCard = document.querySelectorAll('.card')[4] // Quinto card é o Neon (índice 4) (?)
    if (neonCard) {
        const neonBtns = neonCard.querySelectorAll('.icon-btn')
        neonBtns.forEach(btn => {
            btn.classList.remove('disabled') // Reabilitar visualmente
            btn.addEventListener('click', () => {
                send('toggleNeon')
            })
        })
        // Adicionar ID para facilitar updates
        neonCard.querySelector('.card-grid').id = 'neon-container'
    }
})
