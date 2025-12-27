const panel = document.getElementById('panel')

/* =========================
   BOTÕES
========================= */
const windowsButtons = {
    fl: document.getElementById('win-fl'),
    fr: document.getElementById('win-fr'),
    rl: document.getElementById('win-rl'),
    rr: document.getElementById('win-rr')
}

const doorsButtons = {
    fl: document.getElementById('door-fl'),
    fr: document.getElementById('door-fr'),
    rl: document.getElementById('door-rl'),
    rr: document.getElementById('door-rr'),
    hood: document.getElementById('door-hood'),
    trunk: document.getElementById('door-trunk')
}


const seatButtons = {
    driver: document.getElementById('seat-driver'),
    passenger: document.getElementById('seat-passenger'),
    rl: document.getElementById('seat-rl'),
    rr: document.getElementById('seat-rr')
}

const lightButtons = {
    toggle: document.getElementById('light-toggle'),
    beam: document.getElementById('light-beam'),
    xenon: document.getElementById('light-xenon')
}

// Cliques
lightButtons.toggle.onclick = () => send('toggleLights')
lightButtons.beam.onclick   = () => send('toggleHighBeam')
lightButtons.xenon.onclick  = () => send('toggleXenon')


let isDriver = false

/* =========================
   RECEBE MENSAGENS DO LUA
========================= */
window.addEventListener('message', (e) => {
    const d = e.data

    if (d.action === 'open') {
        panel.style.display = 'block'
    }

    if (d.action === 'close') {
        panel.style.display = 'none'
    }

    if (d.action === 'permissions') {
        isDriver = d.isDriver

        // passageiros: tudo desativado exceto seats
        document.querySelectorAll('.icon-btn:not(.seat-btn)').forEach(btn => {
            btn.classList.toggle('disabled', !isDriver)
        })
    }

    if (d.action === 'updateWindows') {
        for (const k in windowsButtons) {
            windowsButtons[k]?.classList.toggle('active', d.windows[k])
            windowsButtons[k]?.classList.toggle('disabled', !d.enabled[k] || !isDriver)
        }
    }

    if (d.action === 'updateDoors') {
        for (const k in doorsButtons) {
            doorsButtons[k]?.classList.toggle('active', d.doors[k])
            doorsButtons[k]?.classList.toggle('disabled', !d.enabled[k] || !isDriver)
        }
    }

    if (d.action === 'updateSeats') {
        for (const k in seatButtons) {
            seatButtons[k]?.classList.toggle('active', d.currentSeat === k)
            seatButtons[k]?.classList.toggle('disabled', !d.seats[k])
        }
    }

    if (d.action === 'setVehicleInfo') {
        const modelEl = document.getElementById('vehicle-model')
        const classEl = document.getElementById('vehicle-class')

        if (modelEl) modelEl.innerText = d.model
        if (classEl) classEl.innerText = d.class
    }

})

/* =========================
   ENVIO PARA LUA
========================= */
function send(action, data = null) {
    fetch(`https://${GetParentResourceName()}/${action}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: data ? JSON.stringify(data) : null
    })
}

/* =========================
   CLIQUES — WINDOWS
========================= */
Object.entries(windowsButtons).forEach(([key, btn]) => {
    if (!btn) return
    btn.onclick = () => {
        if (btn.classList.contains('disabled')) return
        send('toggleWindow', { window: key })
    }
})

/* =========================
   CLIQUES — DOORS
========================= */
Object.entries(doorsButtons).forEach(([key, btn]) => {
    if (!btn) return
    btn.onclick = () => {
        if (btn.classList.contains('disabled')) return
        send('toggleDoor', { door: key })
    }
    
})

/* =========================
   CLIQUES — SEATS
========================= */
Object.entries(seatButtons).forEach(([key, btn]) => {
    if (!btn) return
    btn.onclick = () => {
        if (btn.classList.contains('disabled')) return
        send('changeSeat', { seat: key })
    }
})

/* =========================
   FECHAR MENU
========================= */
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
        send('close')
    }
})
