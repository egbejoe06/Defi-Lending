import { createRouter, createWebHistory } from 'vue-router'
import HomeView from '../views/HomeView.vue'
import FaucetView from '../views/FaucetView.vue'
import LendingBorrowingView from '../views/LendingBorrowingView.vue'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    {
      path: '/',
      name: 'home',
      component: HomeView
    },
    {
      path: '/faucet',
      name: 'faucet',
      component: FaucetView
    },
    {
      path: '/lending',
      name: 'lending',
      component: LendingBorrowingView
    },
  ]
})

export default router
