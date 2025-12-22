class RoomsController < ApplicationController
  helper_method :webpush_public_key

  before_action :set_room, only: %i[ show edit update destroy ]
  before_action :require_room_secret_key, only: %i[show]

  # GET /rooms or /rooms.json
  def index
    @rooms = Room.all
  end

  # GET /rooms/1 or /rooms/1.json
  def show
    if params[:key].present?
      store_key_cookie(params[:key])
      return redirect_to room_path(@room), allow_other_host: false
    end

    @webpush_public_key = webpush_public_key
  end

  # GET /rooms/new
  def new
    @room = Room.new
  end

  # GET /rooms/1/edit
  def edit
  end

  # POST /rooms or /rooms.json
  def create
    @room = Room.new(room_params)

    respond_to do |format|
      if @room.save
        format.html { redirect_to room_path(@room, key: @room.secret_key), notice: "Room was successfully created." }
        format.json { render :show, status: :created, location: @room }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @room.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /rooms/1 or /rooms/1.json
  def update
    respond_to do |format|
      if @room.update(room_params)
        format.html { redirect_to room_path(@room, key: @room.secret_key), notice: "Room was successfully updated." }
        format.json { render :show, status: :ok, location: @room }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @room.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /rooms/1 or /rooms/1.json
  def destroy
    @room.destroy!

    respond_to do |format|
      format.html { redirect_to rooms_path, status: :see_other, notice: "Room was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_room
      @room = Room.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def room_params
      params.fetch(:room, {}).permit
    end

  def require_room_secret_key
    return if key_matches_param? || key_matches_cookie?

    head :not_found
  end

  def valid_secret_key?(value)
    value.match?(/\A[0-9a-f]{8}\z/)
  end

    def secure_compare(expected, actual)
      ActiveSupport::SecurityUtils.secure_compare(expected, actual)
    end

  def webpush_public_key
    Rails.application.config.x.webpush[:public_key].presence
  end

  def key_matches_param?
    provided_key = params[:key].to_s.downcase
    valid_secret_key?(provided_key) && secure_compare(@room.secret_key, provided_key)
  end

  def key_matches_cookie?
    cookie_key = KeyCookie.key_for(@room.id, cookies[:key])
    cookie_key.present? && secure_compare(@room.secret_key, cookie_key)
  end

  def store_key_cookie(key_value)
    existing = cookies[:key].to_s.split(';').map(&:strip).reject(&:blank?)
    entry = "#{@room.id}:#{key_value.downcase}"
    unless existing.include?(entry)
      cookies[:key] = (existing + [entry]).join(';')
    end
  end
end
