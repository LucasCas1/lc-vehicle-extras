// ======================================================
// UTIL
// ======================================================
const RESOURCE = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'lc-vehicle-extras'

function send(action, data = {}) {
    fetch(`https://${RESOURCE}/${action}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data)
    }).catch(() => { /* callback indisponível (ex.: resource reiniciando) */ })
}

// Converte '#rgb' / '#rrggbb' em 'r, g, b'. Retorna null se o formato não for hex.
function hexToRgb(hex) {
    let h = String(hex).trim().replace('#', '')
    if (h.length === 3) h = h.split('').map(c => c + c).join('')
    if (!/^[0-9a-fA-F]{6}$/.test(h)) return null
    const n = parseInt(h, 16)
    return `${(n >> 16) & 255}, ${(n >> 8) & 255}, ${n & 255}`
}

// ======================================================
// CACHE DE ELEMENTOS (consultado uma vez só)
// ======================================================
const $ = (id) => document.getElementById(id)
const root = document.documentElement

const el = {
    panel: $('panel'),
    model: $('vehicle-model'),
    vclass: $('vehicle-class'),
    title: document.querySelector('.title'),
    subtitle: document.querySelector('.subtitle'),
    lights: $('light-toggle'),
    limiter: $('limiter'),
    engine: $('engine-toggle'),
    sigLeft: $('sig-left'),
    sigRight: $('sig-right'),
    hazard: $('hazard'),
    seatBtns: Array.from(document.querySelectorAll('.seat-btn')),
    restrictedCards: ['card-windows', 'card-doors', 'card-signals', 'card-limiter'].map($).filter(Boolean)
}

const byPrefix = (prefix, keys) => Object.fromEntries(keys.map(k => [k, $(`${prefix}-${k}`)]))
const windows = byPrefix('win', ['fl', 'fr', 'rl', 'rr'])
const doors = byPrefix('door', ['fl', 'fr', 'rl', 'rr', 'hood', 'trunk'])
const seats = byPrefix('seat', ['driver', 'passenger', 'rl', 'rr'])

const toggle = (node, cls, on) => { if (node) node.classList.toggle(cls, !!on) }

function applyMap(map, states, cls, invert = false) {
    if (!states) return
    for (const [key, value] of Object.entries(states)) {
        toggle(map[key], cls, invert ? !value : value)
    }
}

// ======================================================
// LUA → NUI
// ======================================================
let configApplied = false

function applyConfig(config) {
    if (!config || configApplied) return
    configApplied = true

    if (config.title && el.title) el.title.textContent = config.title
    if (config.subtitle && el.subtitle) el.subtitle.textContent = config.subtitle

    if (config.color) {
        root.style.setProperty('--primary', config.color)
        const rgb = hexToRgb(config.color)
        if (rgb) root.style.setProperty('--primary-rgb', rgb)
    }
    if (config.textColor) root.style.setProperty('--text-main', config.textColor)
    if (config.mutedColor) root.style.setProperty('--text-muted', config.mutedColor)

    // Traduções: data-i18n troca o texto, data-i18n-title troca a dica (title)
    if (config.locale) {
        document.querySelectorAll('[data-i18n]').forEach(node => {
            const text = config.locale[node.dataset.i18n]
            if (text) node.textContent = text
        })
        document.querySelectorAll('[data-i18n-title]').forEach(node => {
            const text = config.locale[node.dataset.i18nTitle]
            if (text) node.title = text
        })
    }
}

const handlers = {
    open(data) {
        if (el.panel) el.panel.style.display = 'block'
        // Estado inicial agrupado em uma única mensagem
        if (Array.isArray(data.updates)) data.updates.forEach(dispatch)
    },

    // Sync periódico/após ações: só o que mudou, em uma mensagem
    batch(data) {
        if (Array.isArray(data.updates)) data.updates.forEach(dispatch)
    },

    close() {
        if (el.panel) el.panel.style.display = 'none'
    },

    updateLightsState(data) { toggle(el.lights, 'active', data.active) },
    updateLimiterState(data) { toggle(el.limiter, 'active', data.active) },
    updateEngineState(data) { toggle(el.engine, 'active', data.active) },

    updateSeatsState(data) {
        el.seatBtns.forEach(btn => btn.classList.toggle('active', btn.dataset.seat === data.active))
    },

    updateSignalState(data) {
        toggle(el.sigLeft, 'active', data.left)
        toggle(el.sigRight, 'active', data.right)
        toggle(el.hazard, 'active', data.hazard)
    },

    updateWindowsState(data) { applyMap(windows, data.states, 'active') },
    updateDoorsState(data) { applyMap(doors, data.states, 'active') },

    setupVehicleConfig(data) {
        if (data.info) {
            if (el.model) el.model.textContent = data.info.model || 'Unknown'
            if (el.vclass) el.vclass.textContent = data.info.class || 'Unknown'
        }

        applyConfig(data.config)

        // Desabilita o que o veículo não tem
        applyMap(doors, data.doors, 'disabled', true)
        applyMap(seats, data.seats, 'disabled', true)
        applyMap(windows, data.windows, 'disabled', true)

        // Passageiros não controlam janelas/portas/sinalização/motor
        const passenger = data.isDriver === false
        el.restrictedCards.forEach(card => card.classList.toggle('disabled-card', passenger))
    }
}

function dispatch(data) {
    const fn = data && handlers[data.action]
    if (fn) fn(data)
}

window.addEventListener('message', (event) => dispatch(event.data))

// ======================================================
// TECLAS (MENU ABERTO)
// ======================================================
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') send('close')
})

// ======================================================
// CLIQUES
// ======================================================
for (const [key, btn] of Object.entries(windows)) {
    btn?.addEventListener('click', () => send('toggleWindow', { window: key }))
}

for (const [key, btn] of Object.entries(doors)) {
    btn?.addEventListener('click', () => send('toggleDoor', { door: key }))
}

el.seatBtns.forEach(btn => {
    btn.addEventListener('click', () => {
        const seat = btn.dataset.seat
        if (seat) send('changeSeat', { seat })
    })
})

el.lights?.addEventListener('click', () => send('toggleLights'))
el.limiter?.addEventListener('click', () => send('toggleLimiter'))
el.engine?.addEventListener('click', () => send('toggleEngine'))
el.sigLeft?.addEventListener('click', () => send('toggleIndicator', { dir: 'left' }))
el.sigRight?.addEventListener('click', () => send('toggleIndicator', { dir: 'right' }))
el.hazard?.addEventListener('click', () => send('toggleHazard'))
