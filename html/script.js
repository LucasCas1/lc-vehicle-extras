// ======================================================
// UTILIDADE NUI → LUA
// ======================================================
function send(action, data = {}) {
    fetch(`https://${GetParentResourceName()}/${action}`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8'
        },
        body: JSON.stringify(data)
    })
}

// ======================================================
// ABRIR / FECHAR MENU
// ======================================================
window.addEventListener('message', (event) => {
    const data = event.data

    if (data.action === 'open') {
        const panel = document.getElementById('panel')
        if (panel) panel.style.display = 'block'
    }

    if (data.action === 'close') {
        const panel = document.getElementById('panel')
        if (panel) panel.style.display = 'none'
    }
})

// ======================================================
// FECHAR COM ESC
// ======================================================
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
        send('close')
    }
})

// ======================================================
// EVENTOS DE CLIQUE
// ======================================================
document.addEventListener('DOMContentLoaded', () => {

    // ------------------
    // JANELAS
    // ------------------
    document.querySelectorAll('[id^="win-"]').forEach(btn => {
        btn.addEventListener('click', () => {
            btn.classList.toggle('active')

            const id = btn.id.replace('win-', '')
            send('toggleWindow', { window: id })
        })
    })

    // ------------------
    // PORTAS
    // ------------------
    document.querySelectorAll('[id^="door-"]').forEach(btn => {
        btn.addEventListener('click', () => {
            btn.classList.toggle('active')

            const id = btn.id.replace('door-', '')
            send('toggleDoor', { door: id })
        })
    })

    // ------------------
    // ASSENTOS (EXCLUSIVO)
    // ------------------
    document.querySelectorAll('.seat-btn').forEach(btn => {
        btn.addEventListener('click', () => {
            // remove active de todos
            document.querySelectorAll('.seat-btn').forEach(b => {
                b.classList.remove('active')
            })

            btn.classList.add('active')

            const seat = btn.dataset.seat
            if (!seat) return

            send('changeSeat', { seat })
        })
    })

    // ------------------
    // LUZES
    // ------------------
    const lightToggle = document.getElementById('light-toggle')
    if (lightToggle) {
        lightToggle.addEventListener('click', () => {
            lightToggle.classList.toggle('active')
            send('toggleLights')
        })
    }
})

