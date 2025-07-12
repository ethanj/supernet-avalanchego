// SuperNet KV Precompile Transaction Detection and Enhancement
(function() {
  'use strict';

  // KV Precompile Configuration
  const KV_PRECOMPILE_ADDRESS = '0x0300000000000000000000000000000000000001';
  const KV_FUNCTION_SIGNATURES = {
    '0x4ed3885e': 'set(bytes32,bytes)',
    '0x21f8a721': 'get(bytes32)',
    '0xf6a3d24e': 'exists(bytes32)',
    '0x60fe47b1': 'delete(bytes32)',
    '0x4622ab03': 'keys()'
  };

  // Event signatures
  const KV_EVENT_SIGNATURES = {
    '0x1a2a22cb': 'KeySet(bytes32,bytes32,address)',
    '0x2a2a22cb': 'KeyDeleted(bytes32,address)'
  };

  // Function to detect KV precompile transactions
  function detectKVTransaction(txData) {
    if (!txData.to || txData.to.toLowerCase() !== KV_PRECOMPILE_ADDRESS.toLowerCase()) {
      return null;
    }

    const methodId = txData.input ? txData.input.slice(0, 10) : null;
    const functionName = KV_FUNCTION_SIGNATURES[methodId];

    if (functionName) {
      return {
        type: 'kv-precompile',
        function: functionName,
        methodId: methodId,
        isKVTransaction: true
      };
    }

    return null;
  }

  // Function to enhance transaction display
  function enhanceTransactionDisplay() {
    // Find all transaction rows
    const txRows = document.querySelectorAll('tr[data-transaction-hash]');

    txRows.forEach(row => {
      const toCell = row.querySelector('td[data-address-hash]');
      if (toCell && toCell.textContent.toLowerCase().includes(KV_PRECOMPILE_ADDRESS.toLowerCase())) {
        // Add KV precompile badge
        const badge = document.createElement('span');
        badge.className = 'kv-precompile-badge';
        badge.textContent = 'KV';
        badge.title = 'KV Precompile Transaction';

        toCell.appendChild(badge);

        // Try to detect function type from input data
        const inputCell = row.querySelector('td[data-input]');
        if (inputCell) {
          const input = inputCell.getAttribute('data-input');
          const methodId = input ? input.slice(0, 10) : null;
          const functionName = KV_FUNCTION_SIGNATURES[methodId];

          if (functionName) {
            const functionBadge = document.createElement('span');
            functionBadge.className = `tx-type-kv-${functionName.split('(')[0]}`;
            functionBadge.textContent = functionName.split('(')[0].toUpperCase();
            functionBadge.style.marginLeft = '0.5rem';

            toCell.appendChild(functionBadge);
          }
        }
      }
    });
  }

  // Function to enhance contract page
  function enhanceContractPage() {
    const addressElement = document.querySelector('[data-address-hash]');
    if (addressElement &&
        addressElement.textContent.toLowerCase().includes(KV_PRECOMPILE_ADDRESS.toLowerCase())) {

      // Add precompile information banner
      const banner = document.createElement('div');
      banner.className = 'alert alert-info kv-precompile-info';
      banner.innerHTML = `
        <h5><i class="fas fa-database"></i> KV Precompile Contract</h5>
        <p>This is the SuperNet KV (Key-Value) precompile contract that provides on-chain storage functionality.</p>
        <ul>
          <li><strong>set(bytes32,bytes)</strong> - Store a value for a key</li>
          <li><strong>get(bytes32)</strong> - Retrieve a value by key</li>
          <li><strong>exists(bytes32)</strong> - Check if a key exists</li>
          <li><strong>delete(bytes32)</strong> - Delete a key-value pair</li>
          <li><strong>keys()</strong> - Get all stored keys</li>
        </ul>
      `;

      const mainContent = document.querySelector('.card-body');
      if (mainContent) {
        mainContent.insertBefore(banner, mainContent.firstChild);
      }
    }
  }

  // Function to enhance event logs
  function enhanceEventLogs() {
    const eventRows = document.querySelectorAll('.event-log-row');

    eventRows.forEach(row => {
      const addressCell = row.querySelector('[data-address-hash]');
      if (addressCell &&
          addressCell.textContent.toLowerCase().includes(KV_PRECOMPILE_ADDRESS.toLowerCase())) {

        row.classList.add('event-log-kv');

        // Add KV event badge
        const badge = document.createElement('span');
        badge.className = 'kv-precompile-badge';
        badge.textContent = 'KV Event';
        badge.style.marginLeft = '0.5rem';

        addressCell.appendChild(badge);
      }
    });
  }

  // Initialize enhancements when DOM is ready
  function initialize() {
    enhanceTransactionDisplay();
    enhanceContractPage();
    enhanceEventLogs();
  }

  // Run on page load
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initialize);
  } else {
    initialize();
  }

  // Re-run when new content is loaded (for AJAX updates)
  const observer = new MutationObserver(function(mutations) {
    mutations.forEach(function(mutation) {
      if (mutation.addedNodes.length > 0) {
        setTimeout(initialize, 100); // Small delay to ensure content is rendered
      }
    });
  });

  observer.observe(document.body, {
    childList: true,
    subtree: true
  });

})();
