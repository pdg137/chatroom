class Rooms::NotificationSubscriptionsController < ApplicationController
  before_action :set_room
  before_action :require_room_secret_key

  protect_from_forgery with: :exception, except: :focus

  def create
    subscription = @room.notification_subscriptions.find_or_initialize_by(endpoint: subscription_params[:endpoint])
    subscription.p256dh_key = subscription_params.dig(:keys, :p256dh)
    subscription.auth_key = subscription_params.dig(:keys, :auth)
    subscription.client_identifier = subscription_params[:client_id].presence

    if subscription.save
      head :created
    else
      render json: { errors: subscription.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    endpoint = subscription_params[:endpoint]
    subscription = @room.notification_subscriptions.find_by(endpoint: endpoint)
    subscription&.destroy
    head :no_content
  end

  def focus
    subscription = @room.notification_subscriptions.find_by(client_identifier: focus_params[:client_id])
    unless subscription
      head :not_found
      return
    end

    subscription.update!(
      focused: ActiveModel::Type::Boolean.new.cast(focus_params[:focused])
    )
    head :no_content
  end

  private

  def set_room
    @room = Room.find(params.expect(:room_id))
  end

  def subscription_params
    params.require(:subscription).permit(:endpoint, :client_id, keys: %i[p256dh auth])
  end

  def focus_params
    params.require(:focus).permit(:client_id, :focused)
  end

  def require_room_secret_key
    provided_key = params[:key].to_s.downcase
    unless provided_key.match?(/\A[0-9a-f]{8}\z/) && ActiveSupport::SecurityUtils.secure_compare(@room.secret_key, provided_key)
      head :not_found
    end
  end
end
