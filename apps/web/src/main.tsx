import { createRoot } from 'react-dom/client';
import './global.css';
import App from './App';

const root = document.getElementById('root');
if (!root) throw new Error('Missing React root');
createRoot(root).render(<App />);
