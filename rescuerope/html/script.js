window.addEventListener('message', function(event) {
    const data = event.data;
    
    switch(data.type) {
        case 'showUI':
            showUI(data);
            break;
        case 'hideUI':
            hideUI();
            break;
        case 'updateRope':
            updateRopeInfo(data);
            break;
    }
});

function showUI(data) {
    const ropeUI = document.getElementById('ropeUI');
    ropeUI.classList.remove('hidden');
    
    ropeUI.classList.remove('left', 'right');
    ropeUI.classList.add(data.position || 'right');
    
    updateRopeInfo(data);
}

function hideUI() {
    const ropeUI = document.getElementById('ropeUI');
    ropeUI.classList.add('hidden');
}

function updateRopeInfo(data) {
    const currentLength = document.getElementById('currentLength');
    const maxLength = document.getElementById('maxLength');
    const progressFill = document.getElementById('progressFill');
    
    currentLength.textContent = data.length;
    maxLength.textContent = data.maxLength + 'm';
    
    const percentage = (data.length / data.maxLength) * 100;
    progressFill.style.width = percentage + '%';
    
    if (percentage > 80) {
        progressFill.style.background = 'linear-gradient(90deg, #dc2626, #ef4444)';
    } else if (percentage > 50) {
        progressFill.style.background = 'linear-gradient(90deg, #f59e0b, #facc15)';
    } else {
        progressFill.style.background = 'linear-gradient(90deg, #10b981, #34d399)';
    }
}